import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/barcode_sheet.dart';
import '../../widgets/common.dart';
import '../../widgets/nav.dart';
import 'purchase_controller.dart';

/// المشتريات — the supplier invoice, built as page 10 of the design: a header
/// with the vendor and the invoice number, a strip with the date, the payment
/// and the line count, the lines themselves, and the cash total pinned to the
/// bottom edge.
class PurchaseScreen extends ConsumerStatefulWidget {
  const PurchaseScreen({super.key});

  @override
  ConsumerState<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends ConsumerState<PurchaseScreen> {
  final TextEditingController _search = TextEditingController();
  List<Item> _results = const [];
  List<Vendor> _vendors = const [];

  @override
  void initState() {
    super.initState();
    _loadVendors();
  }

  Future<void> _loadVendors() async {
    final vendors = await ref.read(storeProvider).vendors();
    if (!mounted) return;
    setState(() => _vendors = vendors);
    if (vendors.isNotEmpty &&
        ref.read(purchaseControllerProvider).vendor == null) {
      ref.read(purchaseControllerProvider.notifier).setVendor(vendors.first);
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _searchItems(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _results = const []);
      return;
    }
    final items = await ref.read(storeProvider).searchItems(query, limit: 5);
    if (!mounted) return;
    setState(() => _results = items);
  }

  Future<void> _addByBarcode() async {
    final code = await scanBarcode(context);
    if (code == null || !mounted) return;
    final item = await ref.read(storeProvider).itemByCode(code);
    if (!mounted) return;
    if (item == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('مفيش صنف بالباركود $code')),
      );
      return;
    }
    ref.read(purchaseControllerProvider.notifier).addItem(item);
  }

  Future<void> _save() async {
    final invoice = await ref.read(purchaseControllerProvider.notifier).save();
    if (!mounted) return;
    if (invoice == null) {
      final error = ref.read(purchaseControllerProvider).error;
      if (error != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error)));
      }
      return;
    }
    final below = ref.read(purchaseControllerProvider).belowMinimum;
    _search.clear();
    setState(() => _results = const []);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(below
            ? 'تم حفظ الفاتورة ${invoice.grandTotal.grouped} — أقل من الحد الأدنى'
            : 'تم حفظ الفاتورة ${invoice.grandTotal.grouped}'),
      ),
    );
  }

  /// The vendor, the supplier's invoice number and clearing the lines all live
  /// behind the ⋮ in the header, the way the page keeps its top row to two
  /// lines of type.
  Future<void> _options() async {
    final state = ref.read(purchaseControllerProvider);
    final controller = ref.read(purchaseControllerProvider.notifier);
    final code = TextEditingController(text: state.invoiceCode);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
            18, 16, 18, MediaQuery.of(sheetContext).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('المورد',
                style: TextStyle(
                    fontSize: 12, color: kPalette.muted)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final vendor in _vendors)
                  ChoiceChip(
                    label: Text(vendor.name),
                    selected: vendor.id == state.vendor?.id,
                    onSelected: (_) => controller.setVendor(vendor),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('رقم فاتورة المورد',
                style: TextStyle(fontSize: 12, color: kPalette.muted)),
            const SizedBox(height: 6),
            TextField(
              controller: code,
              onChanged: controller.setInvoiceCode,
              decoration: const InputDecoration(hintText: 'مثال P-218'),
            ),
            if (state.lines.isNotEmpty) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () {
                  for (var i = state.lines.length - 1; i >= 0; i--) {
                    controller.removeAt(i);
                  }
                  Navigator.of(sheetContext).pop();
                },
                icon: Icon(Icons.delete_outline, color: kPalette.onHot),
                label: Text('مسح أصناف الفاتورة',
                    style: TextStyle(color: kPalette.onHot)),
              ),
            ],
          ],
        ),
      ),
    );
    code.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final state = ref.watch(purchaseControllerProvider);
    final controller = ref.read(purchaseControllerProvider.notifier);
    final discount = state.lines.fold(Money.zero, (Money sum, line) {
      final price = line.pharmacistPrice ?? line.item.costPrice;
      final percent = line.discountPercent ?? 0;
      return sum +
          Money(price.piasters * line.packs * percent ~/ 100);
    });
    final vendorName = state.vendor?.name ?? 'اختار المورد';
    final code = state.invoiceCode.trim().isEmpty
        ? 'جديدة'
        : state.invoiceCode.trim();

    return Scaffold(
      bottomNavigationBar: const AppNavBar(active: 3),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  InkWell(
                    onTap: _options,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(Icons.more_vert, size: 22, color: palette.ink),
                    ),
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('فاتورة مورد #$code · $vendorName',
                          style: TextStyle(
                              fontSize: 12, color: palette.muted)),
                      Text('فاتورة مشتريات',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: palette.ink,
                              letterSpacing: -0.6)),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                border: Border.symmetric(
                    horizontal: BorderSide(color: palette.line)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Row(
                children: [
                  _cell('التاريخ', _shortDate(DateTime.now())),
                  const SizedBox(width: 22),
                  _cell('الدفع', 'كاش'),
                  const Spacer(),
                  _cell('الأصناف', '${state.lines.length}'),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      onChanged: _searchItems,
                      style: TextStyle(fontSize: 14, color: palette.ink),
                      decoration: const InputDecoration(
                        isDense: true,
                        hintText: 'أضف صنف بالاسم أو الباركود',
                        prefixIcon: Icon(Icons.search, size: 20),
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: _addByBarcode,
                    borderRadius: BorderRadius.circular(Radii.field),
                    child: Container(
                      height: 44,
                      width: 52,
                      decoration: BoxDecoration(
                        color: palette.tint,
                        borderRadius: BorderRadius.circular(Radii.field),
                      ),
                      child: Icon(Icons.qr_code_scanner,
                          size: 22, color: palette.ink),
                    ),
                  ),
                ],
              ),
            ),
            if (_results.isNotEmpty)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                decoration: BoxDecoration(
                  border: Border.all(color: palette.line),
                  borderRadius: BorderRadius.circular(Radii.card),
                ),
                child: Column(
                  children: [
                    for (final item in _results)
                      InkWell(
                        onTap: () {
                          controller.addItem(item);
                          _search.clear();
                          setState(() => _results = const []);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          child: Row(
                            children: [
                              Icon(Icons.add_circle,
                                  size: 20, color: palette.accent),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(item.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: palette.ink)),
                              ),
                              Text(
                                '${item.costPrice.grouped} · ${item.stockPacks} بالمخزن',
                                style: TextStyle(
                                    fontSize: 11, color: palette.muted),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: state.lines.isEmpty
                  ? Center(
                      child: Text('أضف أصناف للفاتورة',
                          style:
                              TextStyle(fontSize: 14, color: palette.muted)),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(top: 4, bottom: 8),
                      itemCount: state.lines.length,
                      itemBuilder: (context, index) => _PurchaseLine(
                        key: ValueKey(state.lines[index].item.id),
                        input: state.lines[index],
                        index: index,
                      ),
                    ),
            ),
            Container(
              decoration: BoxDecoration(
                color: palette.surface,
                border: Border(top: BorderSide(color: palette.line)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text('الإجمالي · ${state.lines.length} أصناف',
                          style:
                              TextStyle(fontSize: 12.5, color: palette.muted)),
                      const Spacer(),
                      Text(state.total.grouped,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: palette.ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ])),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text('خصم المورد',
                          style:
                              TextStyle(fontSize: 12.5, color: palette.muted)),
                      const Spacer(),
                      Text(discount.grouped,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: palette.ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ])),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Divider(color: palette.line, height: 1),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text('المطلوب نقداً',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: palette.ink)),
                      const Spacer(),
                      Text(state.total.grouped,
                          style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              color: palette.ink,
                              letterSpacing: -0.4,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ])),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton.icon(
                      onPressed:
                          state.lines.isEmpty || state.saving ? null : _save,
                      icon: state.saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check, size: 20),
                      label: Text('حفظ الفاتورة · ${state.total.grouped}'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cell(String label, String value) {
    return Row(
      children: [
        Text(label,
            style: TextStyle(fontSize: 11.5, color: kPalette.muted)),
        const SizedBox(width: 6),
        Text(value,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: kPalette.ink)),
      ],
    );
  }

  String _shortDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
}

/// One line of the invoice, as the page draws it: the name and what the box
/// costs, the line total, and one control row with the unit and the count.
class _PurchaseLine extends ConsumerStatefulWidget {
  const _PurchaseLine({
    super.key,
    required this.input,
    required this.index,
  });

  final PurchaseLineInput input;
  final int index;

  @override
  ConsumerState<_PurchaseLine> createState() => _PurchaseLineState();
}

class _PurchaseLineState extends ConsumerState<_PurchaseLine> {
  int _unit = 0; // 0 علبة، 1 شريط

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final controller = ref.read(purchaseControllerProvider.notifier);
    final input = widget.input;
    final parts = input.item.parts == 0 ? 1 : input.item.parts;
    final price = input.pharmacistPrice ?? input.item.costPrice;
    final line = PurchaseLine.price(
      id: 'preview-${input.item.id}',
      item: input.item,
      packs: input.packs,
      bonus: input.bonus,
      salesPrice: input.publicPrice,
      costPrice: input.pharmacistPrice,
      tradeDiscountBasisPoints: (input.discountPercent ?? 0) * 100,
      expiryDate: input.expiryDate.isEmpty ? null : input.expiryDate,
    );
    final expiry =
        input.expiryDate.isEmpty ? input.item.expiryDate : input.expiryDate;

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: palette.line)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(input.item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: palette.ink)),
                    const SizedBox(height: 2),
                    GestureDetector(
                      onTap: _edit,
                      child: Text(
                        '${input.packs} علب × ${price.grouped} · صلاحية ${_expiryText(expiry)}',
                        style:
                            TextStyle(fontSize: 11.5, color: palette.muted),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(line.lineTotal.grouped,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: palette.ink,
                      fontFeatures: const [FontFeature.tabularFigures()])),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Segmented(
                labels: const ['علبة', 'شريط'],
                value: _unit,
                onChanged: (value) => setState(() => _unit = value),
              ),
              const Spacer(),
              QtyStepper(
                value: _unit == 0 ? input.packs : input.packs * parts,
                onChanged: (value) {
                  final packs =
                      _unit == 0 ? value : (value / parts).round().toInt();
                  controller.update(widget.index,
                      (current) => current.copyWith(packs: packs < 0 ? 0 : packs));
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _expiryText(String raw) {
    if (raw.isEmpty) return '—';
    final parts = raw.split('-');
    if (parts.length >= 2) return '${parts[1]}/${parts[0]}';
    return raw;
  }

  /// Prices, the supplier discount and the expiry sit behind the line's
  /// subtitle, so the list itself stays two rows tall per item.
  Future<void> _edit() async {
    final controller = ref.read(purchaseControllerProvider.notifier);
    final input = widget.input;
    final public = TextEditingController(
        text: (input.publicPrice ?? input.item.salesPrice).plain);
    final cost = TextEditingController(
        text: (input.pharmacistPrice ?? input.item.costPrice).plain);
    final discount = TextEditingController(
        text: input.discountPercent == null ? '' : '${input.discountPercent}');
    final expiry = TextEditingController(
        text: input.expiryDate.isEmpty ? input.item.expiryDate : input.expiryDate);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
            18, 16, 18, MediaQuery.of(sheetContext).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(input.item.name,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: kPalette.ink)),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _field('سعر الجمهور', public)),
                const SizedBox(width: 10),
                Expanded(child: _field('سعر الصيدلي', cost)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _field('خصم المورد %', discount)),
                const SizedBox(width: 10),
                Expanded(child: _field('الصلاحية', expiry)),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton(
                  onPressed: () {
                    controller.removeAt(widget.index);
                    Navigator.of(sheetContext).pop();
                  },
                  child: Text('مسح الصنف',
                      style: TextStyle(color: kPalette.onHot)),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () {
                    final publicMoney = Money.tryParse(public.text);
                    final costMoney = Money.tryParse(cost.text);
                    final percent =
                        int.tryParse(discount.text.replaceAll('%', '').trim());
                    controller.update(
                      widget.index,
                      (current) => current.copyWith(
                        publicPrice: publicMoney,
                        pharmacistPrice: costMoney,
                        discountPercent: percent,
                        expiryDate: expiry.text.trim(),
                      ),
                    );
                    Navigator.of(sheetContext).pop();
                  },
                  child: const Text('تم'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    public.dispose();
    cost.dispose();
    discount.dispose();
    expiry.dispose();
  }

  Widget _field(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label,
            style: TextStyle(fontSize: 11.5, color: kPalette.muted)),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          style: TextStyle(fontSize: 14, color: kPalette.ink),
          decoration: const InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          ),
        ),
      ],
    );
  }
}
