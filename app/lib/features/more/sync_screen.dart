import '../../data/error_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/arabic_counts.dart';
import '../../data/providers.dart';
import '../../data/sync/sync_client.dart';
import '../../data/sync/sync_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';

/// المزامنة — a mirror, not a control panel.
///
/// The two columns are the same four numbers: what is on this phone, and what
/// the server says it has. The server column is read live every time the
/// screen opens; it never shows a remembered number as if it were current, and
/// it says it could not reach the server rather than showing zeros.
class SyncScreen extends ConsumerStatefulWidget {
  const SyncScreen({super.key});

  @override
  ConsumerState<SyncScreen> createState() => _SyncScreenState();
}

class _Counts {
  const _Counts(this.items, this.tickets, this.purchases, this.sales);
  final int items;
  final int tickets;
  final int purchases;
  final Money sales;
}

class _SyncScreenState extends ConsumerState<SyncScreen> {
  late Future<({_Counts local, _Counts? server, String? error, bool linked})>
      _state;

  /// The last reason the upload stopped, written by the boot step when a push
  /// throws. Empty means it has not stopped.
  String? _pushError;

  /// Rows in the queue this build cannot name and cannot place. They stay in
  /// the queue: he decides what happens to them, so the screen counts them
  /// instead of the number quietly going down.
  int _unreadable = 0;

  /// Set while the background sync is running, and how long the last one took.
  /// The push happens behind the counter now, so the screen is the only place
  /// that can say it is working rather than stopped.
  String _busy = '';
  int _lastMs = 0;


  @override
  void initState() {
    super.initState();
    _state = _load();
  }

  Future<({_Counts local, _Counts? server, String? error, bool linked})>
      _load() async {
    final store = ref.read(storeProvider);
    _pushError = await store.syncValue('sync.push.error');
    _unreadable = await store.unreadableOutboxCount();
    _busy = (await store.syncValue('sync.busy') ?? '').trim();
    _lastMs = int.tryParse(await store.syncValue('sync.last') ?? '') ?? 0;
    final totals = await store.importTotals();
    final items = (await store.allItems()).length;
    final local =
        _Counts(items, totals.tickets, totals.purchases, totals.salesCashTotal);

    final engine = ref.read(syncEngineProvider);
    final token = await engine.token();
    if (token == null || token.isEmpty) {
      return (local: local, server: null, error: null, linked: false);
    }
    try {
      final summary = await ref.read(syncClientProvider).summary(token);
      var serverItems = 0;
      var serverPurchases = 0;
      for (final row in (summary['entities'] as List? ?? const [])) {
        if (row is! Map) continue;
        final n = (row['n'] as num?)?.toInt() ?? 0;
        if (row['entity'] == 'item') serverItems = n;
        if (row['entity'] == 'purchase') serverPurchases = n;
      }
      final server = _Counts(
        serverItems,
        // Every ticket, not only the cash ones: the phone counts every row
        // it holds, and a mirror that compares 49,257 against 48,174 tells
        // him a thousand invoices are missing when nothing is.
        ((summary['ticketsAll'] ?? summary['tickets']) as num?)?.toInt() ?? 0,
        serverPurchases,
        Money((((summary['cashTotal'] as num?)?.toDouble() ?? 0) * 100).round()),
      );
      return (local: local, server: server, error: null, linked: true);
    } on SyncException catch (error) {
      return (local: local, server: null, error: error.message, linked: true);
    } catch (error) {
      return (local: local, server: null, error: plainError(error), linked: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return SubPage(
      title: 'المزامنة',
      subtitle: 'اللي على الموبايل واللي على السيرفر، جنب بعض',
      actionIcon: Icons.sync_rounded,
      body: FutureBuilder(
        future: _state,
        builder: (context, snapshot) {
          final data = snapshot.data;
          if (data == null) {
            return Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: palette.accent),
              ),
            );
          }
          final local = data.local;
          final server = data.server;
          final state = _stateLine(data.linked, local, server, data.error);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              _panel(palette, title: 'على الموبايل', rows: [
                ('أصناف', groupDigits(local.items)),
                ('فواتير بيع', groupDigits(local.tickets)),
                ('فواتير موردين', groupDigits(local.purchases)),
                ('إجمالي المبيعات', local.sales.grouped),
              ]),
              const SizedBox(height: 10),
              if (server != null)
                _panel(palette, title: 'على السيرفر', rows: [
                  ('أصناف', groupDigits(server.items)),
                  ('فواتير بيع', groupDigits(server.tickets)),
                  ('فواتير موردين', groupDigits(server.purchases)),
                  ('إجمالي المبيعات', server.sales.grouped),
                ]),
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: state.$2,
                  borderRadius: BorderRadius.circular(Radii.card),
                ),
                child: Text(state.$1,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: state.$3)),
              ),
              // The push runs behind the counter now: say so here, or a screen
              // that is waiting looks like a screen that has stopped.
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                      _busy.isNotEmpty
                          ? Icons.sync_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 15,
                      color: palette.muted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _busy.isNotEmpty
                          ? 'المزامنة بتشتغل في الخلفية دلوقتي — تقدر تبيع عادي.'
                          : (_lastMs > 0
                              ? 'آخر مزامنة خدت '
                                  '${(_lastMs / 1000).toStringAsFixed(1)} ثانية.'
                              : 'المزامنة بتشتغل بعد ما التطبيق يفتح.'),
                      textDirection: TextDirection.rtl,
                      style:
                          TextStyle(fontSize: 11.5, color: palette.muted),
                    ),
                  ),
                ],
              ),
              // Only when there is something to say: a zero is not news, and
              // this line is about rows that are stuck, not a statistic.
              if (_unreadable > 0) ...[
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: palette.warm,
                    borderRadius: BorderRadius.circular(Radii.card),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.report_gmailerrorred_rounded,
                          size: 16, color: palette.onWarm),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${groupDigits(_unreadable)} سطر في الطابور محتاج '
                          'مراجعة — سايبناه زي ما هو ومش هيتشال لوحده.',
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                              color: palette.onWarm),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  /// What the two columns say together, in his words.
  (String, Color, Color) _stateLine(
      bool linked, _Counts local, _Counts? server, String? error) {
    final palette = kPalette;
    if (!linked) {
      return (
        'الموبايل مش مربوط بصيدلية على السيرفر — ادخل برقمك وكلمة السر من الإعدادات.',
        palette.warm,
        palette.onWarm
      );
    }
    if (server == null) {
      return (
        'مش عارف يوصل للسيرفر دلوقتي${error == null ? '' : ' ($error)'} — '
            'الأرقام اللي فوق هي اللي على الموبايل.',
        palette.warm,
        palette.onWarm
      );
    }
    if (server.tickets == local.tickets &&
        server.items == local.items &&
        server.purchases == local.purchases) {
      return (
        'كله مرفوع — الموبايل والسيرفر زي بعض.',
        palette.tint,
        palette.accent
      );
    }
    if (local.tickets > server.tickets) {
      final left = local.tickets - server.tickets;
      // A push that stopped says why, in his words. A silent stop is worse
      // than a slow one: it looks like nothing is happening at all.
      final why = _pushError?.trim() ?? '';
      if (why.isNotEmpty) {
        return (
          'الرفع وقف — $why · فاضل ${kInvoices.of(left)}.',
          palette.hot,
          palette.onHot
        );
      }
      return (
        'فاضل ${kInvoices.of(left)} تطلع للسيرفر.',
        palette.warm,
        palette.onWarm
      );
    }
    if (server.tickets > local.tickets) {
      return (
        'السيرفر فيه فواتير أكتر من الموبايل — نزّلهم من شاشة الاسترجاع.',
        palette.warm,
        palette.onWarm
      );
    }
    // Name the difference, and only the difference: a banner that lists two
    // things when one of them matches sends him looking in the wrong place.
    final gaps = <String>[
      if (local.items != server.items)
        '${kItems.noun} ${groupDigits(local.items - server.items)}',
      if (local.purchases != server.purchases)
        'فواتير الموردين ${groupDigits(local.purchases - server.purchases)}',
    ];
    return (
      gaps.isEmpty
          ? 'فيه فرق بين الموبايل والسيرفر.'
          : 'فيه فرق: ${gaps.join(' · ')}.',
      palette.warm,
      palette.onWarm
    );
  }

  Widget _panel(Palette palette,
      {required String title, required List<(String, String)> rows}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: palette.muted)),
          const SizedBox(height: 8),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Text(row.$1,
                      style: TextStyle(fontSize: 12.5, color: palette.ink)),
                  const Spacer(),
                  Text(row.$2,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
