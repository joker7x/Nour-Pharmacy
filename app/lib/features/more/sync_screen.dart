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

  /// The bulk upload, when he pressed «ارفع كل الداتا دلوقتي». It runs in
  /// pages in front of him, and it stops the moment he leaves the screen.
  bool _uploading = false;
  String _uploadLine = '';
  int _uploaded = 0;
  int _uploadTotal = 0;

  @override
  void initState() {
    super.initState();
    _state = _load();
  }

  Future<({_Counts local, _Counts? server, String? error, bool linked})>
      _load() async {
    final store = ref.read(storeProvider);
    _pushError = await store.syncValue('sync.push.error');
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
        (summary['tickets'] as num?)?.toInt() ?? 0,
        serverPurchases,
        Money((((summary['cashTotal'] as num?)?.toDouble() ?? 0) * 100).round()),
      );
      return (local: local, server: server, error: null, linked: true);
    } on SyncException catch (error) {
      return (local: local, server: null, error: error.message, linked: true);
    } catch (error) {
      return (local: local, server: null, error: '$error', linked: true);
    }
  }

  /// The bulk upload, run in pages in front of him until the two sides are
  /// equal or it fails. Leaving the screen stops it between pages; the stored
  /// offsets mean the next burst or the next launch carries on from there.
  Future<void> _uploadAll(_Counts local) async {
    setState(() {
      _uploading = true;
      _uploaded = 0;
      _uploadTotal = local.tickets;
      _uploadLine = '';
    });
    final engine = ref.read(syncEngineProvider);
    try {
      while (mounted) {
        final report = await engine.pushHistory(maxOps: 300,
            onProgress: (what, done, total) {
          if (!mounted) return;
          setState(() {
            _uploadLine = what;
            _uploaded = done;
            _uploadTotal = total;
          });
        });
        if (report.left <= 0) break;
        if (!mounted) return;
        // A breath between bursts so the counter, or anything he opened on
        // top of this screen, keeps answering.
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
    } catch (error) {
      if (mounted) {
        setState(() => _uploadLine = '$error');
      }
    } finally {
      if (mounted) {
        setState(() {
          _uploading = false;
          _state = _load();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return SubPage(
      title: 'المزامنة',
      subtitle: 'اللي على الموبايل واللي على السيرفر، جنب بعض',
      actionIcon: Icons.sync,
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
              if (_uploading) ...[
                const SizedBox(height: 10),
                Text(
                    _uploadTotal == 0
                        ? 'بيرفع…'
                        : 'بيرفع ${groupDigits(_uploaded)} من ${groupDigits(_uploadTotal)}',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: palette.muted)),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  minHeight: 4,
                  value: _uploadTotal == 0
                      ? null
                      : (_uploaded / _uploadTotal).clamp(0.0, 1.0),
                  backgroundColor: palette.surface,
                  color: palette.accent,
                ),
              ],
              // The bulk, once, on his terms. It disappears the moment the two
              // sides are equal: nothing stays on screen inviting him to
              // upload what is already there.
              if (!_uploading &&
                  server != null &&
                  (local.tickets > server.tickets ||
                      local.items > server.items ||
                      local.purchases > server.purchases)) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: () => _uploadAll(local),
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.accent,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Radii.button)),
                    ),
                    child: Text('ارفع كل الداتا دلوقتي',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: palette.onAccent)),
                  ),
                ),
                const SizedBox(height: 6),
                Text('بيمشي صفحة صفحة، ولو خرجت من الشاشة بيقف وي كمّل لوحده بعدين.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: palette.muted)),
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
          'الرفع وقف — $why · فاضل ${groupDigits(left)} فاتورة.',
          palette.hot,
          palette.onHot
        );
      }
      return (
        'فاضل ${groupDigits(left)} فاتورة تطلع للسيرفر.',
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
    return (
      'فيه فرق في الأصناف أو فواتير الموردين.',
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
