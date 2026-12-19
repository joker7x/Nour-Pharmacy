import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/arabic_counts.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/sub_page.dart';
import '../../widgets/range_sheet.dart';
import 'purchase_invoice_sheet.dart';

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
  late Future<List<PurchaseInvoice>> _all;
  final TextEditingController _query = TextEditingController();
  int _range = 0; // 0 الكل، 1 الشهر ده، 2 آخر 3 شهور
  DateTime? _from;
  DateTime? _to;

  /// When an item is picked the list is every invoice that carried it, across
  /// all dates: the date chips step aside and the header says how much of that
  /// item was bought and what it cost.
  Item? _item;

  /// Which supplier, and which state: the two things he narrows a supplier
  /// invoice by when he is looking for one in particular.
  Vendor? _vendor;
  String? _status;

  @override
  void initState() {
    super.initState();
    _all = _load();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// The whole archive, oldest first reachable: the list is filtered in memory
  /// so typing never waits on the database.
  Future<List<PurchaseInvoice>> _load() {
    return ref
        .read(storeProvider)
        .purchasesBetween('2000-01-01', todayKey(DateTime.now()));
  }

  bool _inRange(PurchaseInvoice invoice) {
    if (_item != null) return true;
    final from = switch (_range) {
      1 => DateTime(DateTime.now().year, DateTime.now().month, 1),
      2 => DateTime(DateTime.now().year, DateTime.now().month - 2, 1),
      _ => _from,
    };
    final to = switch (_range) {
      1 || 2 => DateTime.now(),
      _ => _to,
    };
    final date = DateTime.tryParse(invoice.invoiceDate);
    if (date == null) return true;
    if (from != null && date.isBefore(DateTime(from.year, from.month, from.day))) {
      return false;
    }
    if (to != null && date.isAfter(DateTime(to.year, to.month, to.day))) {
      return false;
    }
    return true;
  }

  /// `15/12`, `15/12/2026` and `2026-12-15` all find the same day.
  bool _matchesDate(String query, String invoiceDate) {
    final text = query.trim();
    final date = DateTime.tryParse(invoiceDate);
    if (date == null) return false;
    final pieces = text.split(RegExp(r'[/\-.]'));
    if (pieces.length == 2) {
      final day = int.tryParse(pieces[0]);
      final month = int.tryParse(pieces[1]);
      if (day == null || month == null) return false;
      return date.day == day && date.month == month;
    }
    if (pieces.length == 3) {
      final first = int.tryParse(pieces[0]);
      final second = int.tryParse(pieces[1]);
      final third = int.tryParse(pieces[2]);
      if (first == null || second == null || third == null) return false;
      if (first > 31) {
        // yyyy-mm-dd
        return date.year == first && date.month == second && date.day == third;
      }
      return date.day == first && date.month == second && date.year == third;
    }
    return false;
  }

  bool _hasItem(PurchaseInvoice invoice) {
    final item = _item;
    if (item == null) return true;
    return invoice.lines.any((line) => line.itemId == item.id);
  }

  /// How many boxes of the picked item the shown invoices carried, and what
  /// those boxes cost: the two numbers he asked for.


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
  }

  bool _matches(PurchaseInvoice invoice, String query) {
    if (query.isEmpty) return true;
    final text = query.toLowerCase();
    if (invoice.invoiceCode.toLowerCase().contains(text)) return true;
    if (invoice.vendorName.toLowerCase().contains(text)) return true;
    return _matchesDate(query, invoice.invoiceDate);
  }

  /// من and إلى in one chip, because two chips cannot both fit on the line
  /// once the labels grow. The chip carries the range it holds and opens the
  /// range picker.
  Future<void> _pickRange() async {
    final picked = await pickShopRange(
      context,
      from: _from,
      to: _to,
      preset: _from == null && _to == null ? _range : null,
      presets: const ['الكل', 'الشهر ده', 'آخر 3 شهور'],
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (picked.preset != null) {
        _range = picked.preset!;
        _from = null;
        _to = null;
      } else {
        _range = 0;
        _from = picked.from;
        _to = picked.to;
      }
      _all = _load();
    });
  }

  String _rangeLabel() {
    String two(int value) => value.toString().padLeft(2, '0');
    final from = _from;
    final to = _to;
    if (from != null && to != null) {
      return '${two(from.day)}/${two(from.month)} — ${two(to.day)}/${two(to.month)}';
    }
    return switch (_range) {
      1 => 'الشهر ده',
      2 => 'آخر 3 شهور',
      _ => 'المدة',
    };
  }

  Widget _rangeChipPick() {
    final palette = kPalette;
    final on = (_from != null && _to != null) || _range != 0;
    return InkWell(
      onTap: _pickRange,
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
            Icon(Icons.event,
                size: 14, color: on ? palette.accent : palette.muted),
            const SizedBox(width: 4),
            Text(_rangeLabel(),
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: on ? palette.accent : palette.muted)),
          ],
        ),
      ),
    );
  }


  Widget _vendorChip() {
    final palette = kPalette;
    final on = _vendor != null;
    return InkWell(
      onTap: _pickVendor,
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
            Icon(Icons.local_shipping_outlined,
                size: 14, color: on ? palette.accent : palette.muted),
            const SizedBox(width: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(_vendor?.name ?? 'المورد',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: on ? palette.accent : palette.muted)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip() {
    final palette = kPalette;
    final on = _status != null;
    final label = switch (_status) {
      'returned' => 'مرتجعة',
      'received' => 'مستلمة',
      _ => 'الحالة',
    };
    return InkWell(
      onTap: () => setState(() {
        _status = switch (_status) {
          null => 'received',
          'received' => 'returned',
          _ => null,
        };
      }),
      borderRadius: BorderRadius.circular(Radii.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: on ? palette.tint : palette.surface,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(color: on ? palette.accent : palette.line),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: on ? palette.accent : palette.muted)),
      ),
    );
  }

  Future<void> _pickVendor() async {
    final vendors = await ref.read(storeProvider).vendors();
    if (!mounted) return;
    final picked = await showModalBottomSheet<Vendor>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => _VendorList(vendors: vendors),
    );
    if (picked == null || !mounted) return;
    setState(() => _vendor = picked.id == 0 ? null : picked);
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return FutureBuilder<List<PurchaseInvoice>>(
      future: _all,
      builder: (context, snapshot) {
        final all = snapshot.data ?? const <PurchaseInvoice>[];
        final query = _query.text.trim();
        final rows = all
            .where(_hasItem)
            .where((invoice) => _vendor == null || invoice.vendorId == _vendor!.id)
            .where((invoice) => _status == null || invoice.status == _status)
            .where((invoice) => _inRange(invoice))
            .where((invoice) => _matches(invoice, query))
            .toList();
        final total =
            rows.fold(Money.zero, (Money sum, invoice) => sum + invoice.grandTotal);

        return SubPage(
          title: '${kInvoices.of(rows.length)} · ${total.grouped}',
          subtitle: 'فواتير المشتريات',
          back: '/purchase',
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _query,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(fontSize: 14, color: palette.ink),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'رقم الفاتورة أو المورد أو التاريخ',
                    hintStyle: TextStyle(fontSize: 13, color: palette.muted),
                    prefixIcon:
                        Icon(Icons.search, size: 20, color: palette.muted),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            icon: Icon(Icons.close,
                                size: 18, color: palette.muted),
                            onPressed: () {
                              _query.clear();
                              setState(() {});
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
                    _rangeChipPick(),
                    _vendorChip(),
                    _statusChip(),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Container(
                height: 1,
                color: palette.line,
                margin: const EdgeInsets.only(top: 4),
              ),
              Expanded(
                child: rows.isEmpty
                    ? Center(
                        child: Text(
                          all.isEmpty
                              ? 'لسه مفيش فواتير محفوظة'
                              : 'مفيش فاتورة بالشكل ده',
                          style:
                              TextStyle(fontSize: 13, color: palette.muted),
                        ),
                      )
                    : ListView.separated(
                        padding: EdgeInsets.zero,
                        itemCount: rows.length,
                        separatorBuilder: (_, __) => Divider(
                            height: 1, color: palette.line),
                        itemBuilder: (context, index) {
                          final invoice = rows[index];
                          return InkWell(
                            onTap: () => showPurchaseInvoice(context, invoice),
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
            ],
          ),
        );
      },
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
    if (choice == 'edit') {
      await context.push('/purchase', extra: invoice);
      if (!mounted) return;
      setState(() => _all = _load());
      return;
    }
    final ok = await _confirmVoid(invoice);
    if (!ok || !mounted) return;
    final result = await ref.read(voidPurchaseProvider)(invoice.id);
    if (!mounted) return;
    setState(() => _all = _load());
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
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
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
      constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8),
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
                                Text('${item.itemCode} · ${kBoxes.of(item.stockPacks)}',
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
