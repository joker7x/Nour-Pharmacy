import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/label_printer.dart';
import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';
import '../../widgets/states.dart';

/// لواصق الفاتورة — every sticker a supplier invoice needs, in one go.
///
/// The invoice that just landed is the list: one row an item, the copies it
/// came in as boxes, and a tick he can take off for a line he does not want to
/// sticker. Printing is one press, on one cable, calibrated once.
class InvoiceLabelsScreen extends ConsumerStatefulWidget {
  const InvoiceLabelsScreen({super.key, this.invoice});

  final PurchaseInvoice? invoice;

  @override
  ConsumerState<InvoiceLabelsScreen> createState() =>
      _InvoiceLabelsScreenState();
}

class _Line {
  _Line(this.line, this.copies);

  final PurchaseLine line;
  int copies;
  bool on = true;
}

class _InvoiceLabelsScreenState extends ConsumerState<InvoiceLabelsScreen> {
  PurchaseInvoice? _invoice;
  List<_Line> _lines = const [];
  bool _loading = true;
  bool _printing = false;
  String? _outcome;
  String _pageMode = 'sticker';

  int get _total => _lines.where((l) => l.on).fold(0, (sum, l) => sum + l.copies);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final store = ref.read(storeProvider);
    final mode = await pageModeOf(store);
    var invoice = widget.invoice;
    if (invoice == null) {
      final recent = await store.purchasesMatching(limit: 1);
      invoice = recent.isEmpty ? null : recent.first;
    }
    if (!mounted) return;
    setState(() {
      _invoice = invoice;
      _lines = [
        for (final line in invoice?.lines ?? const <PurchaseLine>[])
          _Line(line, line.packs < 1 ? 1 : line.packs),
      ];
      _pageMode = mode;
      _loading = false;
    });
  }

  Future<void> _print() async {
    final store = ref.read(storeProvider);
    final chosen = _lines.where((line) => line.on && line.copies > 0).toList();
    if (chosen.isEmpty) return;
    setState(() {
      _printing = true;
      _outcome = null;
    });
    final printer = const LabelPrinter();
    final devices = await printer.attached();
    if (devices.isEmpty) {
      if (!mounted) return;
      setState(() {
        _printing = false;
        _outcome = 'الطابعة مش متوصلة. وصّل الكابل وارجع جرّب.';
      });
      return;
    }
    final device = devices.first;
    final settings = await store.appSettings();
    final shop = (settings['shop_name'] ?? '').trim();
    var sent = 0;
    var failed = 0;
    String? firstFailure;
    for (var i = 0; i < chosen.length; i++) {
      final item = await store.itemById(chosen[i].line.itemId);
      if (item == null) {
        failed++;
        firstFailure ??= '${chosen[i].line.name}: الصنف مش موجود في المخزون';
        continue;
      }
      final result = await printer.print(
        store: store,
        item: item,
        copies: chosen[i].copies,
        pharmacy: shop.isEmpty ? 'الصيدلية' : shop,
        on: device,
        calibrate: i == 0,
      );
      if (result.ok) {
        sent += chosen[i].copies;
      } else {
        failed++;
        firstFailure ??= '${chosen[i].line.name}: ${result.message ?? 'مفيش رد'}';
      }
    }
    if (!mounted) return;
    setState(() {
      _printing = false;
      _outcome = failed == 0
          ? 'اتبعت $sent ليبل في ${chosen.length} صنف.'
          : 'اتبعت $sent ليبل، و$failed صنف ما اطبعش. أول واحد: $firstFailure';
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final invoice = _invoice;
    return SubPage(
      title: 'لواصق الفاتورة',
      subtitle: _loading
          ? 'بيقرا الفاتورة'
          : invoice == null
              ? 'مفيش فاتورة مشتريات'
              : '${invoice.vendorName} · ${invoice.invoiceCode}',
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : invoice == null
              ? EmptyState(
                  icon: Icons.print_rounded,
                  title: 'مفيش فاتورة مشتريات',
                  reason: 'سجّل فاتورة مشتريات الأول، وبعدها كل صنف فيها بياخد ليبل من هنا',
                  actionLabel: 'افتح المشتريات',
                  onAction: () => context.go('/purchase'),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  children: [
                    if (_outcome != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: _outcome!.startsWith('اتبعت')
                              ? palette.tint
                              : palette.hot,
                          borderRadius: BorderRadius.circular(Radii.field),
                        ),
                        child: Text(_outcome!,
                            textAlign: TextAlign.end,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _outcome!.startsWith('اتبعت')
                                    ? palette.ink
                                    : palette.onHot)),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        textDirection: TextDirection.rtl,
                        children: [
                          Text('صفحة الطابعة',
                              style: TextStyle(
                                  fontSize: 11.5, color: palette.muted)),
                          const SizedBox(width: 8),
                          for (final option in const [
                            ('page28', '28 مم · اتنين'),
                            ('page25', '25 مم · اتنين'),
                            ('sticker', '12.5 مم · واحد'),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: ChoiceChip(
                                label: Text(option.$2,
                                    style: const TextStyle(fontSize: 11.5)),
                                selected: _pageMode == option.$1,
                                onSelected: (_) async {
                                  setState(() => _pageMode = option.$1);
                                  await ref
                                      .read(storeProvider)
                                      .setAppSetting(kLabelPageKey, option.$1);
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                    for (final row in _lines)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(Radii.card),
                          border: Border.all(color: palette.line),
                        ),
                        child: Row(
                          children: [
                            Checkbox(
                              value: row.on,
                              onChanged: (on) =>
                                  setState(() => row.on = on ?? false),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(row.line.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.end,
                                      style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: palette.ink)),
                                  Text(
                                      'وصل ${row.line.packs} علبة'
                                      '${row.line.bonus > 0 ? ' + ${row.line.bonus} بونص' : ''}',
                                      style: TextStyle(
                                          fontSize: 11.5, color: palette.muted)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            _copies(palette, row),
                          ],
                        ),
                      ),
                  ],
                ),
      footer: invoice == null
          ? null
          : Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _printing || _total == 0 ? null : _print,
                  child: Text(
                    _printing ? 'بيبعت…' : 'اطبع $_total ليبل',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _copies(Palette palette, _Line row) => Row(
        children: [
          InkWell(
            onTap: row.copies > 1
                ? () => setState(() => row.copies--)
                : null,
            child: Icon(Icons.remove_circle_rounded,
                size: 22, color: row.copies > 1 ? palette.ink : palette.line),
          ),
          SizedBox(
            width: 30,
            child: Text('${row.copies}',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: palette.ink)),
          ),
          InkWell(
            onTap: row.copies < 99 ? () => setState(() => row.copies++) : null,
            child: Icon(Icons.add_circle_rounded,
                size: 22, color: row.copies < 99 ? palette.ink : palette.line),
          ),
        ],
      );
}
