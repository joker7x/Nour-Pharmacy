import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/revision.dart';
import '../../data/arabic_counts.dart';
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';
import '../../widgets/states.dart';
import 'purchase_invoice_sheet.dart';
import 'purchase_pdf.dart';
import '../invoices/filter_sheet.dart';
import '../../data/invoice_filter.dart';

/// Every supplier invoice the shop has saved, searched the way he looks for
/// one: by the supplier's name, by the invoice number, or by the day it was
/// entered. The range filter reaches back years, not just this month.
class PurchaseArchiveScreen extends ConsumerStatefulWidget {
  const PurchaseArchiveScreen({super.key});

  @override
  ConsumerState<PurchaseArchiveScreen> createState() =>
      _PurchaseArchiveScreenState();
}

class _PurchaseArchiveScreenState extends ConsumerState<PurchaseArchiveScreen> {
  /// The same filter the sales archive uses, so the two archives behave the
  /// same way: one period, one search box, one supplier, one state.
  InvoiceFilter _filter = const InvoiceFilter();
  final TextEditingController _query = TextEditingController();

  /// When an item is picked the list is every invoice that carried it, across
  /// all dates, and the header counts that item's invoices and money.
  Item? _item;

  /// A page of the archive, the count and money behind the whole filter, and
  /// whether there is more to fetch. His 1,718 supplier invoices are not built
  /// on the phone in one go.
  List<PurchaseInvoice> _rows = const [];
  InvoiceSummary _summary = InvoiceSummary.empty;
  bool _loading = true;
  bool _more = false;
  bool _hasMore = false;

  static const int _page = 100;

  @override
  void initState() {
    super.initState();
    _reload();
    // A supplier invoice saved on the purchase screen lands here behind him.
    // One page of rows, filtered in SQL: cheap enough to read again.
    ref.listenManual(booksRevisionProvider, (_, __) {
      if (!mounted) return;
      _reload();
    });
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// The filter, done in the store: the header and the list come from the same
  /// WHERE, so the count can never disagree with what he sees.
  Future<void> _reload() async {
    setState(() => _loading = true);
    final store = ref.read(storeProvider);
    final summary = await store.purchasesSummary(
      from: _filter.fromIso,
      to: _filter.toIso,
      query: _filter.query,
      status: _filter.status,
      vendorId: _filter.vendorId,
      itemId: _item?.id,
    );
    final rows = await store.purchasesMatching(
      from: _filter.fromIso,
      to: _filter.toIso,
      query: _filter.query,
      status: _filter.status,
      vendorId: _filter.vendorId,
      itemId: _item?.id,
      limit: _page,
    );
    if (!mounted) return;
    setState(() {
      _summary = summary;
      _rows = rows;
      _hasMore = rows.length == _page;
      _loading = false;
    });
  }

  Future<void> _loadMore() async {
    if (_more || !_hasMore) return;
    setState(() => _more = true);
    final rows = await ref.read(storeProvider).purchasesMatching(
          from: _filter.fromIso,
          to: _filter.toIso,
          query: _filter.query,
          status: _filter.status,
          vendorId: _filter.vendorId,
          itemId: _item?.id,
          limit: _page,
          offset: _rows.length,
        );
    if (!mounted) return;
    setState(() {
      _rows = [..._rows, ...rows];
      _hasMore = rows.length == _page;
      _more = false;
    });
  }

  Future<void> _openFilter() async {
    final vendors = await ref.read(storeProvider).vendors();
    if (!mounted) return;
    final picked = await showInvoiceFilter(context,
        filter: _filter, purchases: true, vendors: vendors);
    if (picked == null || !mounted) return;
    setState(() => _filter = picked);
    await _reload();
  }

  Future<void> _clearFilter() async {
    setState(() {
      _filter = const InvoiceFilter();
      _item = null;
      _query.clear();
    });
    await _reload();
  }

  Future<void> _pickItem() async {
    final items = await ref.read(storeProvider).allItems();
    if (!mounted) return;
    final picked = await showModalBottomSheet<Item>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => _ItemPickerSheet(items: items),
    );
    if (picked == null || !mounted) return;
    setState(() => _item = picked);
    await _reload();
  }

  /// What the search matched on this row, or null when he is not searching.
  String? _matchedLabel(PurchaseInvoice invoice) {
    switch (_filter.matchOfPurchase(invoice)) {
      case InvoiceMatch.number:
        return 'مطابقة رقم الفاتورة';
      case InvoiceMatch.party:
        return 'مطابقة اسم المورد';
      case InvoiceMatch.item:
        return 'مطابقة صنف في الفاتورة';
      case InvoiceMatch.none:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final narrowed = _filter.narrowed + (_item == null ? 0 : 1);
    return SubPage(
      title: '${kInvoices.of(_summary.count)} · ${_summary.total.grouped}',
      subtitle: 'فواتير المشتريات',
      back: '/purchase',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _query,
              onChanged: (value) {
                _filter = _filter.copyWith(query: value);
                _reload();
              },
              style: TextStyle(fontSize: 14, color: palette.ink),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'رقم الفاتورة أو المورد أو الصنف',
                hintStyle: TextStyle(fontSize: 13, color: palette.muted),
                prefixIcon: Icon(Icons.search, size: 20, color: palette.muted),
                suffixIcon: _filter.query.isEmpty
                    ? null
                    : IconButton(
                        icon: Icon(Icons.close, size: 18, color: palette.muted),
                        onPressed: () {
                          _query.clear();
                          _filter = _filter.copyWith(query: '');
                          _reload();
                        },
                      ),
              ),
            ),
          ),
          // The chips wrap onto a second line rather than running off the
          // side of his phone: a long item name must not hide a chip.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _itemChip(),
                _filterChip(narrowed),
                if (narrowed > 0) _clearChip(),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Container(height: 1, color: palette.line),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                Flexible(
                  child: Text(_filter.periodLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: palette.ink)),
                ),
                if (_filter.status != null) ...[
                  const SizedBox(width: 8),
                  Text(_filter.status == 'returned' ? 'مرتجعة' : 'مستلمة',
                      style: TextStyle(fontSize: 12, color: palette.muted)),
                ],
                if (_filter.vendorName != null) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(_filter.vendorName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: palette.muted)),
                  ),
                ],
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                      narrowed == 0 ? 'كل فواتير المشتريات' : 'الفلتر شغّال',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(fontSize: 10.5, color: palette.muted)),
                ),
              ],
            ),
          ),
          Container(height: 1, color: palette.line),
          Expanded(
            child: _loading
                ? Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: palette.accent),
                    ),
                  )
                : _rows.isEmpty
                    ? EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: _summary.count == 0 && narrowed == 0
                            ? 'لسه مفيش فواتير مشتريات'
                            : 'مفيش فاتورة بالشكل ده',
                        reason: narrowed == 0
                            ? 'أول ما تسجّل فاتورة مشتريات هتلاقيها هنا'
                            : _query.text.trim().isEmpty
                                ? 'الفلتر شغّال'
                                : 'بحث «${_query.text.trim()}»',
                        actionLabel: narrowed == 0 ? null : 'امسح الفلتر',
                        onAction: narrowed == 0 ? null : _clearFilter,
                      )
                    : NotificationListener<ScrollNotification>(
                        onNotification: (note) {
                          if (note.metrics.pixels >
                              note.metrics.maxScrollExtent - 400) {
                            _loadMore();
                          }
                          return false;
                        },
                        child: ListView.separated(
                          padding: EdgeInsets.zero,
                          itemCount: _rows.length + (_hasMore ? 1 : 0),
                          separatorBuilder: (_, __) =>
                              Divider(height: 1, color: palette.line),
                          itemBuilder: (context, index) {
                            if (index >= _rows.length) {
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                child: Center(
                                  child: Text(
                                      _more
                                          ? 'بيجيب الباقي…'
                                          : 'لسه فيه ${_summary.count - _rows.length} فاتورة — اسحب لتحت',
                                      style: TextStyle(
                                          fontSize: 11.5,
                                          color: palette.muted)),
                                ),
                              );
                            }
                            final invoice = _rows[index];
                            return InkWell(
                              onTap: () async {
                                final asked =
                                    await showPurchaseInvoice(context, invoice);
                                if (!mounted || asked == null) return;
                                if (asked == 'edit') {
                                  await context.push('/purchase',
                                      extra: invoice);
                                  if (mounted) _reload();
                                } else if (asked == 'print') {
                                  await _printInvoice(invoice);
                                }
                              },
                              onLongPress: () => _actions(invoice),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 12),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                              invoice.status == 'voided'
                                                  ? 'فاتورة رقم ${invoice.invoiceCode} · ملغاة'
                                                  : 'فاتورة رقم ${invoice.invoiceCode}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: palette.ink)),
                                          Text(
                                            '${invoice.vendorName} · '
                                            '${_shortDate(invoice.invoiceDate)} · '
                                            '${kItems.of(invoice.lines.length)}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: 10.5,
                                                color: palette.muted),
                                          ),
                                          if (_matchedLabel(invoice) != null)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.only(top: 2),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 1),
                                                decoration: BoxDecoration(
                                                  color: palette.tint,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          Radii.pill),
                                                ),
                                                child: Text(
                                                  _matchedLabel(invoice)!,
                                                  style: TextStyle(
                                                      fontSize: 9.5,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: palette.accent),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Text(
                                      invoice.grandTotal.grouped,
                                      textDirection: TextDirection.ltr,
                                      style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: palette.ink,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures()
                                          ]),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(int narrowed) {
    final palette = kPalette;
    final on = narrowed > 0;
    return InkWell(
      onTap: _openFilter,
      borderRadius: BorderRadius.circular(Radii.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: on ? palette.tint : palette.surface,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(color: on ? palette.accent : palette.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.filter_list,
                size: 14, color: on ? palette.accent : palette.muted),
            const SizedBox(width: 4),
            Text(on ? 'فلتر $narrowed' : 'فلتر',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: on ? palette.accent : palette.muted)),
          ],
        ),
      ),
    );
  }

  Widget _clearChip() {
    final palette = kPalette;
    return InkWell(
      onTap: _clearFilter,
      borderRadius: BorderRadius.circular(Radii.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: palette.hot,
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.close, size: 13, color: palette.onHot),
            const SizedBox(width: 3),
            Text('مسح', style: TextStyle(fontSize: 12, color: palette.onHot)),
          ],
        ),
      ),
    );
  }

  /// تعديل reopens the saved invoice with its lines; إلغاء puts the boxes
  /// back out of the shop and marks the row ملغاة. Nothing is deleted.
  Future<void> _actions(PurchaseInvoice invoice) async {
    final palette = kPalette;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: Row(
                children: [
                  Text('فاتورة رقم ${invoice.invoiceCode}',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                  const Spacer(),
                  Text(invoice.grandTotal.grouped,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                ],
              ),
            ),
            _sheetRow(sheetContext, 'طباعة الفاتورة', 'print'),
            _sheetRow(sheetContext, 'مشاركة الفاتورة', 'share'),
            if (invoice.status != 'voided') ...[
              _sheetRow(sheetContext, 'تعديل الفاتورة', 'edit'),
              _sheetRow(sheetContext, 'إلغاء الفاتورة', 'void'),
            ],
            _sheetRow(sheetContext, 'رجوع', 'cancel'),
          ],
        ),
      ),
    );
    if (!mounted || choice == null || choice == 'cancel') return;
    if (choice == 'print' || choice == 'share') {
      await _printInvoice(invoice, share: choice == 'share');
      return;
    }
    if (choice == 'edit') {
      await context.push('/purchase', extra: invoice);
      if (!mounted) return;
      _reload();
      return;
    }
    final ok = await _confirmVoid(invoice);
    if (!ok || !mounted) return;
    final result = await ref.read(voidPurchaseProvider)(invoice.id);
    await _afterVoid(invoice, result);
  }

  /// The invoice as an 80 mm page: printed, or handed to Android to share.
  Future<void> _printInvoice(PurchaseInvoice invoice,
      {bool share = false}) async {
    final settings = await ref.read(storeProvider).appSettings();
    final shop = (settings['shop_name'] ?? '').trim();
    final bytes = await purchasePdf(
      invoice,
      pharmacy: shop.isEmpty ? 'الصيدلية' : shop,
      phone: (settings['phone'] ?? '').trim(),
    );
    if (!mounted) return;
    if (!share) {
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: 'purchase-${invoice.invoiceCode}',
      );
    } else {
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'purchase-${invoice.invoiceCode}.pdf',
      );
    }
  }

  /// Puts the boxes back out of the shop and says plainly what could not come
  /// back because it was already sold. Nothing is deleted.
  Future<void> _afterVoid(PurchaseInvoice invoice,
      ({PurchaseInvoice invoice, VoidResult result}) result) async {
    if (!mounted) return;
    _reload();
    if (!result.result.isShort) return;
    final short = result.result.shortfalls;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kPalette.surface,
        title: Text('الفاتورة اتلغت',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: kPalette.ink)),
        content: Text(
          'اتشال من المخزن اللي كان موجود بس. الباقي اتباع قبل كده:\n'
          '${short.map((line) => '${line.name}: ${line.packs} علبة و${line.units} شريط').join('\n')}',
          style: TextStyle(fontSize: 13, color: kPalette.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('تمام',
                style: TextStyle(fontSize: 14, color: kPalette.accent)),
          ),
        ],
      ),
    );
  }

  Widget _sheetRow(BuildContext context, String label, String value) {
    final palette = kPalette;
    return InkWell(
      onTap: () => Navigator.of(context).pop(value),
      // A fixed height on every row, and the label centred in it: a sheet of
      // uneven rows is where a tap lands on the row above the one he read.
      child: Container(
        width: double.infinity,
        height: 54,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: palette.line)),
        ),
        child: Text(label,
            textAlign: TextAlign.end,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: value == 'void' ? palette.danger : palette.ink)),
      ),
    );
  }

  Future<bool> _confirmVoid(PurchaseInvoice invoice) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kPalette.surface,
        title: Text('إلغاء فاتورة رقم ${invoice.invoiceCode}؟',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: kPalette.ink)),
        content: Text(
            'العلب ترجع تخرج من المخزن والفاتورة تفضل في الأرشيف مكتوب عليها ملغاة.',
            style: TextStyle(fontSize: 13, color: kPalette.muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('رجوع',
                style: TextStyle(fontSize: 14, color: kPalette.ink)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('تأكيد',
                style: TextStyle(fontSize: 14, color: kPalette.accent)),
          ),
        ],
      ),
    );
    return answer == true;
  }

  Widget _itemChip() {
    final palette = kPalette;
    final on = _item != null;
    return InkWell(
      onTap: _pickItem,
      borderRadius: BorderRadius.circular(Radii.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: on ? palette.tint : palette.surface,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(color: on ? palette.accent : palette.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.medication_outlined,
                size: 14, color: on ? palette.accent : palette.muted),
            const SizedBox(width: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 130),
              child: Text(
                on ? _item!.name : 'الصنف',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: on ? palette.accent : palette.muted),
              ),
            ),
            if (on) ...[
              const SizedBox(width: 4),
              Icon(Icons.close, size: 14, color: palette.accent),
            ],
          ],
        ),
      ),
    );
  }

  /// `15/12` for the row, the year only when it is not this one.
  String _shortDate(String isoDate) {
    final date = DateTime.tryParse(isoDate);
    if (date == null) return isoDate;
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    if (date.year == DateTime.now().year) return '$day/$month';
    return '$day/$month/${date.year}';
  }
}

/// The shelf, searchable by name or code, for picking the item an invoice
/// search is about.
class _ItemPickerSheet extends StatefulWidget {
  const _ItemPickerSheet({required this.items});

  final List<Item> items;

  @override
  State<_ItemPickerSheet> createState() => _ItemPickerSheetState();
}

class _ItemPickerSheetState extends State<_ItemPickerSheet> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final text = _search.text.trim().toLowerCase();
    final rows = widget.items
        .where((item) =>
            text.isEmpty ||
            item.name.toLowerCase().contains(text) ||
            item.itemCode.toLowerCase().contains(text))
        .toList();
    return ConstrainedBox(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('اختار الصنف',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: palette.ink)),
            const SizedBox(height: 10),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              autofocus: true,
              style: TextStyle(fontSize: 14, color: palette.ink),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'اسم الصنف أو الكود',
                hintStyle: TextStyle(fontSize: 13, color: palette.muted),
                prefixIcon: Icon(Icons.search, size: 20, color: palette.muted),
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: rows.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: palette.line),
                itemBuilder: (context, index) {
                  final item = rows[index];
                  return InkWell(
                    onTap: () => Navigator.of(context).pop(item),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(item.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: palette.ink)),
                                Text(
                                    '${item.itemCode} · ${kBoxes.of(item.stockPacks)}',
                                    style: TextStyle(
                                        fontSize: 10.5, color: palette.muted)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The suppliers he has, searched by name, with «كل الموردين» at the top.
class _VendorList extends StatefulWidget {
  const _VendorList({required this.vendors});

  final List<Vendor> vendors;

  @override
  State<_VendorList> createState() => _VendorListState();
}

class _VendorListState extends State<_VendorList> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final rows = widget.vendors
        .where((v) => _query.trim().isEmpty || v.name.contains(_query.trim()))
        .toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 14, 16, MediaQuery.of(context).viewInsets.bottom + 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(fontSize: 14, color: kPalette.ink),
            decoration: const InputDecoration(
              isDense: true,
              hintText: 'ابحث باسم المورد',
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            ),
          ),
          const SizedBox(height: 8),
          ListTile(
            dense: true,
            title: Text('كل الموردين',
                style: TextStyle(fontSize: 13.5, color: kPalette.accent)),
            onTap: () => Navigator.of(context)
                .pop(const Vendor(id: 0, name: 'كل الموردين')),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: rows.length,
              itemBuilder: (context, i) => ListTile(
                dense: true,
                title: Text(rows[i].name,
                    style: TextStyle(fontSize: 13.5, color: kPalette.ink)),
                onTap: () => Navigator.of(context).pop(rows[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
