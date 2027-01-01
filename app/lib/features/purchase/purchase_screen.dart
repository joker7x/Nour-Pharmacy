import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/scan_lookup.dart';

import '../../data/invoice_codes.dart';
import '../../data/item_search.dart' show foldForSearch, matchesLoose;
import '../../data/vendor_order.dart';
import '../../data/invoice_guard.dart';
import '../../data/providers.dart';
import '../../data/arabic_counts.dart';
import '../../data/expiry_text.dart';
import 'purchase_line_sheet.dart';
import '../../theme/tokens.dart';
import '../../widgets/barcode_sheet.dart';
import '../../widgets/common.dart';
import 'ai/ai_invoice_sheet.dart';
import 'ai/invoice_reading_screen.dart';
import '../../widgets/notice.dart';
import '../../widgets/states.dart';
import '../../widgets/nav.dart';
import 'purchase_controller.dart';
import 'purchase_pdf.dart';

/// المشتريات — the supplier invoice, built as page 10 of the design: a header
/// with the vendor and the invoice number, a strip with the date, the payment
/// and the line count, the lines themselves, and the cash total pinned to the
/// bottom edge.
class PurchaseScreen extends ConsumerStatefulWidget {
  const PurchaseScreen({super.key, this.invoice});

  /// The invoice he is correcting, when he opened a saved one from the
  /// archive. Null on a fresh invoice.
  final PurchaseInvoice? invoice;

  @override
  ConsumerState<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends ConsumerState<PurchaseScreen> {
  /// The last failure on this invoice, kept on the screen until it is dealt
  /// with. A save that did not land is not a four-second message.
  String? _error;

  final TextEditingController _search = TextEditingController();
  List<Item> _results = const [];
  List<Vendor> _vendors = const [];

  @override
  void initState() {
    super.initState();
    // A supplier invoice is an invoice: the sync waits while it is open.
    invoiceOpen.value = true;
    final existing = widget.invoice;
    if (existing != null) {
      // The lines come back first so the sheet never opens empty over a
      // saved invoice.
      ref.read(purchaseControllerProvider.notifier).edit(existing);
    } else {
      _loadVendors();
    }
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

  final NoticeController _notice = NoticeController();

  @override
  void dispose() {
    invoiceOpen.value = false;
    _notice.dispose();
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
    final item = await itemForScan(ref.read(storeProvider), code);
    if (!mounted) return;
    if (item == null) {
      setState(() => _error = 'مفيش صنف بالباركود $code');
      return;
    }
    setState(() => _error = null);
    ref.read(purchaseControllerProvider.notifier).addItem(item);
  }

  /// Opens the invoice by reading it: a photo, a voice note, or the lines
  /// typed out. The reading screen ties each line to an item and the review
  /// screen asks before anything is written.
  Future<void> _startAiInvoice() async {
    final input = await showAiInvoiceSheet(context);
    if (input == null || !mounted) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AiInvoiceReadingScreen(input: input)),
    );
    if (saved == true && mounted) {
      _notice.say('اتحفظت فاتورة المورد في المخزون');
    }
  }

  Future<void> _save() async {
    // The same supplier invoice number twice is his call, not the app's: it is
    // asked once, with the number, and it goes through if he says yes.
    final code = ref.read(purchaseControllerProvider).invoiceCode.trim();
    if (code.isNotEmpty && code != '-') {
      final already = await invoiceWithCode(
        ref.read(storeProvider),
        code,
        exceptId: ref.read(purchaseControllerProvider.notifier).editingId,
      );
      if (already != null && mounted) {
        final go = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: kPalette.surface,
            title: Text('الرقم $code مستعمل قبل كده',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: kPalette.ink)),
            content: Text(
                'فاتورة تانية من ${already.vendorName} بنفس الرقم. تكمل؟',
                style: TextStyle(fontSize: 13, color: kPalette.muted)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text('رجوع',
                    style: TextStyle(fontSize: 14, color: kPalette.ink)),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text('كمّل',
                    style: TextStyle(fontSize: 14, color: kPalette.accent)),
              ),
            ],
          ),
        );
        if (go != true || !mounted) return;
      }
    }
    final invoice = await ref.read(purchaseControllerProvider.notifier).save();
    if (!mounted) return;
    if (invoice == null) {
      final error = ref.read(purchaseControllerProvider).error;
      if (error != null) setState(() => _error = error);
      return;
    }
    final below = ref.read(purchaseControllerProvider).belowMinimum;
    _search.clear();
    setState(() => _results = const []);
    _notice.say(below
        ? 'تم حفظ الفاتورة ${invoice.grandTotal.grouped} — أقل من الحد الأدنى'
        : 'تم حفظ الفاتورة ${invoice.grandTotal.grouped}');
  }

  /// The vendor, the supplier's invoice number and clearing the lines all live
  /// behind the ⋮ in the header, the way the page keeps its top row to two
  /// lines of type.
  Future<void> _options() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => _InvoiceOptionsSheet(vendors: _vendors),
    );
    await _loadVendors();
  }

  /// Prints the invoice on the page as it stands, saved or not.
  Future<void> _printDraft() async {
    final state = ref.read(purchaseControllerProvider);
    if (state.lines.isEmpty) {
      setState(() => _error = 'الفاتورة فاضية — ضيف صنف قبل الطباعة');
      return;
    }
    final now = DateTime.now();
    final settings = await ref.read(storeProvider).appSettings();
    final shop = (settings['shop_name'] ?? '').trim();
    final invoice = PurchaseInvoice(
      id: 'draft',
      invoiceCode:
          state.invoiceCode.trim().isEmpty ? 'جديدة' : state.invoiceCode.trim(),
      vendorId: state.vendor?.id ?? 0,
      vendorName: state.vendor?.name ?? 'من غير مورد',
      invoiceDate: '${now.year.toString().padLeft(4, '0')}-'
          '${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}',
      time: '${now.hour.toString().padLeft(2, '0')}:'
          '${now.minute.toString().padLeft(2, '0')}',
      lines: state.priced,
      subtotal: state.grossTotal,
      taxTotal: Money.zero,
      discountTotal: state.discountTotal,
      grandTotal: state.total,
      status: 'draft',
    );
    final bytes = await purchasePdf(
      invoice,
      pharmacy: shop.isEmpty ? 'الصيدلية' : shop,
      phone: (settings['phone'] ?? '').trim(),
    );
    if (!mounted) return;
    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: 'purchase-${invoice.invoiceCode}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final state = ref.watch(purchaseControllerProvider);
    final controller = ref.read(purchaseControllerProvider.notifier);
    final discount = state.discountTotal;
    final vendorName = state.vendor?.name ?? 'اختار المورد';
    final code =
        state.invoiceCode.trim().isEmpty ? 'جديدة' : state.invoiceCode.trim();

    return Scaffold(
      bottomNavigationBar: const AppNavBar(active: 3),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (_error != null)
              ErrorCard(
                message: _error!,
                onRetry: () => setState(() => _error = null),
              ),
            NoticeLine(controller: _notice),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  InkWell(
                    onTap: _options,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child:
                          Icon(Icons.more_vert_rounded, size: 22, color: palette.ink),
                    ),
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: () => context.push('/purchase-archive'),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(Icons.history_rounded, size: 22, color: palette.ink),
                    ),
                  ),
                  const SizedBox(width: 4),
                  // The invoice as it stands, before it is even saved: the
                  // distributor's paper often has to be signed there and then.
                  InkWell(
                    onTap: _printDraft,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(Icons.print_rounded,
                          size: 22, color: palette.ink),
                    ),
                  ),
                  const SizedBox(width: 4),
                  // The chat: the invoice opened from a photograph, matched
                  // line by line, and edited by talking to it.
                  InkWell(
                    onTap: () => context.push('/chat'),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(Icons.forum_rounded,
                          size: 22, color: palette.ink),
                    ),
                  ),
                  const SizedBox(width: 4),
                  // The invoice read from a photo or a voice note instead of
                  // typed line by line.
                  InkWell(
                    onTap: _startAiInvoice,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(Icons.auto_awesome_rounded,
                          size: 22, color: palette.accent),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('فاتورة مورد رقم $code · $vendorName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style:
                                TextStyle(fontSize: 12, color: palette.muted)),
                        Text('فاتورة مشتريات',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: palette.ink,
                                letterSpacing: -0.6)),
                      ],
                    ),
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
                  Expanded(child: _cell('التاريخ', _shortDate(DateTime.now()))),
                  const SizedBox(width: 12),
                  Expanded(child: _cell('الدفع', 'كاش')),
                  const SizedBox(width: 12),
                  Expanded(child: _cell('الأصناف', '${state.lines.length}')),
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
                        prefixIcon: Icon(Icons.search_rounded, size: 20),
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
                      child: Icon(Icons.qr_code_scanner_rounded,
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
                              Icon(Icons.add_circle_rounded,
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
                          style: TextStyle(fontSize: 14, color: palette.muted)),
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
                      Text('الإجمالي · ${kItems.of(state.lines.length)}',
                          style:
                              TextStyle(fontSize: 12.5, color: palette.muted)),
                      const Spacer(),
                      Text(state.grossTotal.grouped,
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
                          : const Icon(Icons.check_rounded, size: 20),
                      label: Text(
                          '${ref.read(purchaseControllerProvider.notifier).editingId == null ? 'حفظ الفاتورة' : 'حفظ التعديل'} · ${state.total.grouped}'),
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
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: kPalette.muted)),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: kPalette.ink)),
        ),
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
  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final controller = ref.read(purchaseControllerProvider.notifier);
    final input = widget.input;
    final public = input.publicPrice ?? input.item.salesPrice;
    final line = PurchaseLine.price(
      id: 'preview-${input.item.id}',
      item: input.item,
      packs: input.packs,
      bonus: input.bonus,
      salesPrice: input.publicPrice,
      // One base for the whole invoice: سعر الجمهور. The percent comes off it
      // once, in PurchaseLine.price, so the row, the sheet and the footer can
      // never disagree.
      costPrice: input.publicPrice ?? input.item.salesPrice,
      discount: input.discount,
      expiryDate: input.expiryDate.isEmpty ? null : input.expiryDate,
    );
    final expiry =
        input.expiryDate.isEmpty ? input.item.expiryDate : input.expiryDate;

    return GestureDetector(
      // A long press on the line opens the item itself: its barcodes, its
      // price, its name. The line keeps the price he typed - only the next
      // line for this item picks up the new one.
      onLongPress: () async {
        final saved = await context.push<Item>('/item-edit', extra: input.item);
        if (saved == null || !mounted) return;
        controller.update(widget.index, (line) => line.copyWith(item: saved));
      },
      child: Container(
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          // The two numbers he checks against the paper: what
                          // the box costs the public, and what it costs him
                          // after the supplier's percent.
                          Text(
                            'سعر الجمهور ${public.grouped} · سعر الصيدلي ${_boxAfter(line, public, input.packs).grouped}',
                            style:
                                TextStyle(fontSize: 11.5, color: palette.ink),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '${kBoxes.of(input.packs)} · صلاحية ${_expiryText(expiry)}',
                            style:
                                TextStyle(fontSize: 11, color: palette.muted),
                          ),
                        ],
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
              Text('عدد العلب',
                  style: TextStyle(fontSize: 12, color: palette.muted)),
              const Spacer(),
              // A supplier invoice is counted in whole boxes, never in strips:
              // the pack is only split later, at the counter.
              QtyStepper(
                value: input.packs,
                onChanged: (value) => controller.update(
                    widget.index,
                    (current) =>
                        current.copyWith(packs: value < 0 ? 0 : value)),
              ),
              const SizedBox(width: 10),
              // The line's own discount, one tap away and never behind the
              // price sheet: he types it as he reads the supplier's invoice.
              _discountChip(),
            ],
          ),
          ],
        ),
      ),
    );
  }

  /// The line's discount, always visible on the count row: a tap opens the
  /// small sheet, no need to go through the prices first.
  Widget _discountChip() {
    final palette = kPalette;
    final discount = widget.input.discount;
    final on = discount != null && discount.isNotEmpty;
    final label = !on
        ? 'خصم'
        : discount.isPercent
            ? 'خصم ${discount.plain}%'
            : 'خصم ${discount.plain}';
    return Flexible(
      child: InkWell(
        onTap: _openDiscount,
        borderRadius: BorderRadius.circular(Radii.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: on ? palette.tint : palette.surface,
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(color: on ? palette.accent : palette.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // No percent glyph here: the chip reads «خصم» and nothing else.
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: on ? palette.accent : palette.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openDiscount() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) =>
          _LineDiscountSheet(input: widget.input, index: widget.index),
    );
  }

  /// What the box costs this line after its own discount, the number he reads
  /// back against the supplier's invoice.
  Money _boxAfter(PurchaseLine line, Money listPrice, int packs) {
    if (line.discountAmount.isZero || packs <= 0) return listPrice;
    return Money(line.lineTotal.piasters ~/ packs);
  }

  String _expiryText(String raw) {
    if (raw.isEmpty) return '—';
    return expiryLabel(raw);
  }

  /// Prices, the supplier discount and the expiry sit behind the line's
  /// subtitle, so the list itself stays two rows tall per item.
  Future<void> _edit() async {
    final controller = ref.read(purchaseControllerProvider.notifier);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => PurchaseLineSheet(
        input: widget.input,
        onSave: (publicMoney, expiry, discount) => controller.update(
          widget.index,
          (current) => current.copyWith(
            publicPrice: publicMoney,
            discount: discount,
            clearDiscount: discount == null,
            // سعر الصيدلي is the public price less the line's percent; it is
            // never typed on its own.
            pharmacistPrice: publicMoney,
            // 0128, 012028 and 15/06/2027 all land as a month; a cleared field
            // goes back to the catalog's date.
            expiryDate: expiry,
          ),
        ),
        onRemove: () => controller.removeAt(widget.index),
      ),
    );
  }
}

/// The ⋮ sheet: pick the supplier, type the supplier's invoice number, or
/// clear the lines. Its own widget so the controllers live and die with the
/// sheet instead of outliving it.
class _InvoiceOptionsSheet extends ConsumerStatefulWidget {
  const _InvoiceOptionsSheet({required this.vendors});

  final List<Vendor> vendors;

  @override
  ConsumerState<_InvoiceOptionsSheet> createState() =>
      _InvoiceOptionsSheetState();
}

class _InvoiceOptionsSheetState extends ConsumerState<_InvoiceOptionsSheet> {
  late final TextEditingController _code;
  late final TextEditingController _find;
  String _needle = '';

  /// How many suppliers are drawn before he types: a sheet of 584 pills is not
  /// a choice, it is a wall.
  static const int _shown = 12;

  @override
  void initState() {
    super.initState();
    _code = TextEditingController(
        text: ref.read(purchaseControllerProvider).invoiceCode);
    _find = TextEditingController();
  }

  /// The suppliers in the order he deals with them: the ones with an invoice
  /// this month first, by what he spent, then the rest by name. Built once per
  /// sheet from one GROUP BY.
  Future<List<Vendor>> _ordered() async {
    final store = ref.read(storeProvider);
    final now = DateTime.now();
    final totals = await store.vendorTotals(
        todayKey(DateTime(now.year, now.month)), todayKey(now));
    return orderVendorsByActivity(widget.vendors, totals);
  }

  @override
  void dispose() {
    _code.dispose();
    _find.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final state = ref.watch(purchaseControllerProvider);
    final controller = ref.read(purchaseControllerProvider.notifier);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          18, 16, 18, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('المورد', style: TextStyle(fontSize: 12, color: palette.muted)),
          const SizedBox(height: 6),
          TextField(
            controller: _find,
            onChanged: (v) => setState(() => _needle = v.trim()),
            decoration: const InputDecoration(
              isDense: true,
              hintText: 'اكتب اسم المورد أو رقمه',
              prefixIcon: Icon(Icons.search_rounded, size: 18),
            ),
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<Vendor>>(
            future: _ordered(),
            builder: (context, snapshot) {
              final all = snapshot.data ?? widget.vendors;
              final needle = foldForSearch(_needle);
              final matching = needle.isEmpty
                  ? all
                  : [
                      for (final v in all)
                        if (matchesLoose(v.name, needle) ||
                            matchesLoose(v.shortname, needle) ||
                            matchesLoose(v.telephone, needle))
                          v
                    ];
              final shown =
                  matching.take(needle.isEmpty ? _shown : 40).toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final vendor in shown)
                        ChoiceChip(
                          label: Text(vendor.name),
                          selected: vendor.id == state.vendor?.id,
                          onSelected: (_) => controller.setVendor(vendor),
                        ),
                      ActionChip(
                        avatar:
                            Icon(Icons.add_rounded, size: 16, color: palette.accent),
                        label: Text('مورد جديد',
                            style: TextStyle(
                                color: palette.accent,
                                fontWeight: FontWeight.w600)),
                        onPressed: () async {
                          final vendor = await showModalBottomSheet<Vendor>(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: palette.surface,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(18)),
                            ),
                            builder: (_) => const _NewVendorSheet(),
                          );
                          if (vendor == null) return;
                          controller.setVendor(vendor);
                          if (!context.mounted) return;
                          Navigator.of(context).pop();
                        },
                      ),
                    ],
                  ),
                  if (needle.isEmpty && matching.length > shown.length)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                          'و${kSuppliers.of(matching.length - shown.length)} تاني — اكتب للبحث',
                          style: TextStyle(fontSize: 11, color: palette.muted)),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Text('رقم فاتورة المورد',
              style: TextStyle(fontSize: 12, color: palette.muted)),
          const SizedBox(height: 6),
          TextField(
            controller: _code,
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
                Navigator.of(context).pop();
              },
              icon: Icon(Icons.delete_rounded, color: palette.onHot),
              label: Text('مسح أصناف الفاتورة',
                  style: TextStyle(color: palette.onHot)),
            ),
          ],
        ],
      ),
    );
  }
}

/// A supplier he has never bought from before: name and a phone number, saved
/// once, then selected on the invoice he is entering.
class _NewVendorSheet extends ConsumerStatefulWidget {
  const _NewVendorSheet();

  @override
  ConsumerState<_NewVendorSheet> createState() => _NewVendorSheetState();
}

class _NewVendorSheetState extends ConsumerState<_NewVendorSheet> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final store = ref.read(storeProvider);
    final existing = await store.vendors();
    var maxId = 0;
    for (final vendor in existing) {
      if (vendor.id > maxId) maxId = vendor.id;
    }
    final created = Vendor(
      id: maxId + 1,
      name: name,
      shortname: name.split(' ').first,
      telephone: _phone.text.trim(),
    );
    await store.upsertVendor(created);
    if (!mounted) return;
    Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          18, 16, 18, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('مورد جديد',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: palette.ink)),
          const SizedBox(height: 4),
          Text('اسم المورد والتليفون، ويتحفظ في القائمة',
              style: TextStyle(fontSize: 12, color: palette.muted)),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'اسم المورد'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(hintText: 'التليفون'),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: Sizes.button,
            child: FilledButton(
              onPressed: _save,
              child: const Text('حفظ المورد'),
            ),
          ),
        ],
      ),
    );
  }
}

/// The discount on one supplier line, as he reads it off the supplier's
/// invoice: كل صنف ليه خصم لوحده على علبة معينة أو عدد علب. A number that is
/// pounds or a percent, taken off each box or off the line, with the money it
/// takes off shown underneath as he types.
class _LineDiscountSheet extends ConsumerStatefulWidget {
  const _LineDiscountSheet({required this.input, required this.index});

  final PurchaseLineInput input;
  final int index;

  @override
  ConsumerState<_LineDiscountSheet> createState() => _LineDiscountSheetState();
}

class _LineDiscountSheetState extends ConsumerState<_LineDiscountSheet> {
  late final TextEditingController _value;
  late bool _isPercent;

  @override
  void initState() {
    super.initState();
    final current = widget.input.discount;
    _value = TextEditingController(
        text: current == null || current.isEmpty ? '' : current.plain);
    // A percent is the default: that is how the suppliers' invoices read.
    _isPercent = current?.isPercent ?? true;
    _value.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  int get _packs => widget.input.packs < 1 ? 1 : widget.input.packs;

  /// What he typed, in the shape he chose: piasters for pounds, hundredths of
  /// a percent for a percent, so 7.5 is 7.5%.
  LineDiscount? get _typed {
    final text = _value.text.trim().replaceAll('%', '').replaceAll(',', '');
    if (text.isEmpty) return null;
    final amount = Money.tryParse(text);
    if (amount == null || amount.piasters <= 0) return null;
    // Always on the box. A stored per-line discount still loads and still
    // counts; the screen just no longer offers it.
    return LineDiscount(cents: amount.piasters, isPercent: _isPercent);
  }

  PurchaseLine get _line => PurchaseLine.price(
        id: 'preview-${widget.input.item.id}',
        item: widget.input.item,
        packs: _packs,
        bonus: widget.input.bonus,
        salesPrice: widget.input.publicPrice,
        costPrice: widget.input.publicPrice ?? widget.input.item.salesPrice,
        discount: _typed,
        expiryDate:
            widget.input.expiryDate.isEmpty ? null : widget.input.expiryDate,
      );

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final line = _line;
    final height = MediaQuery.of(context).size.height;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: height * 0.85),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            18, 14, 18, MediaQuery.of(context).viewInsets.bottom + 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.input.item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: palette.ink)),
              const SizedBox(height: 2),
              Text('خصم الصنف · ${kBoxes.of(_packs)}',
                  style: TextStyle(fontSize: 11.5, color: palette.muted)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(_isPercent ? 'الخصم %' : 'الخصم ج.م',
                            style: TextStyle(
                                fontSize: 11.5, color: palette.muted)),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _value,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          textDirection: TextDirection.ltr,
                          style: TextStyle(fontSize: 14, color: palette.ink),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: '0',
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Segmented(
                    labels: const ['جنيه', '٪'],
                    value: _isPercent ? 1 : 0,
                    onChanged: (value) =>
                        setState(() => _isPercent = value == 1),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // The discount is always on the box: that is how every one of his
              // invoices reads. A lump sum on the whole invoice lives in the
              // footer, not on a line.
              Text('الخصم على العلبة',
                  style: TextStyle(fontSize: 11.5, color: palette.muted)),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                  color: palette.tint,
                  borderRadius: BorderRadius.circular(Radii.field),
                ),
                child: Column(
                  children: [
                    // The number he checks against the paper: what the box
                    // costs him after the percent, quantity aside.
                    _row(
                        'سعر الصيدلي للعلبة',
                        Money(line.lineTotal.piasters ~/ _packs).grouped,
                        palette.ink,
                        bold: true),
                    const SizedBox(height: 6),
                    _row('قبل الخصم', line.grossValue.grouped, palette.muted),
                    const SizedBox(height: 6),
                    _row(
                        'اللي اتخصم',
                        line.discountAmount.grouped,
                        line.discountAmount.isZero
                            ? palette.muted
                            : palette.accent),
                    const SizedBox(height: 6),
                    _row('إجمالي السطر', line.lineTotal.grouped, palette.ink,
                        bold: true),
                    const SizedBox(height: 6),
                    // The sum he does in his head, spelled out.
                    Text(
                      'إجمالي السطر = $_packs × ${Money(line.lineTotal.piasters ~/ _packs).grouped}',
                      textAlign: TextAlign.end,
                      style: TextStyle(fontSize: 10.5, color: palette.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // The quiet way out first, then the full-width action at the
              // bottom of the sheet, the way every other sheet in the app
              // closes.
              Center(
                child: TextButton(
                  onPressed: () {
                    ref.read(purchaseControllerProvider.notifier).update(
                        widget.index,
                        (current) => current.copyWith(clearDiscount: true));
                    Navigator.of(context).pop();
                  },
                  child:
                      Text('مسح الخصم', style: TextStyle(color: palette.onHot)),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: () {
                    final typed = _typed;
                    ref.read(purchaseControllerProvider.notifier).update(
                          widget.index,
                          (current) => typed == null
                              ? current.copyWith(clearDiscount: true)
                              : current.copyWith(discount: typed),
                        );
                    Navigator.of(context).pop();
                  },
                  child: const Text('تم'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, Color color, {bool bold = false}) {
    return Row(
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: kPalette.muted)),
        const Spacer(),
        Text(value,
            style: TextStyle(
                fontSize: bold ? 14 : 13,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()])),
      ],
    );
  }
}
