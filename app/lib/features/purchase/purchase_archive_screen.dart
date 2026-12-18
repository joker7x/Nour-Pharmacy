import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/arabic_counts.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/sub_page.dart';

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
  int _itemPacks(List<PurchaseInvoice> rows) {
    final item = _item;
    if (item == null) return 0;
    var packs = 0;
    for (final invoice in rows) {
      for (final line in invoice.lines) {
        if (line.itemId == item.id) packs += line.packs;
      }
    }
    return packs;
  }

  Money _itemValue(List<PurchaseInvoice> rows) {
    final item = _item;
    if (item == null) return Money.zero;
    var total = Money.zero;
    for (final invoice in rows) {
      for (final line in invoice.lines) {
        if (line.itemId == item.id) total += line.lineTotal;
      }
    }
    return total;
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
  }

  bool _matches(PurchaseInvoice invoice, String query) {
    if (query.isEmpty) return true;
    final text = query.toLowerCase();
    if (invoice.invoiceCode.toLowerCase().contains(text)) return true;
    if (invoice.vendorName.toLowerCase().contains(text)) return true;
    return _matchesDate(query, invoice.invoiceDate);
  }

  Future<void> _pickDate(bool from) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (from ? _from : _to) ?? now,
      firstDate: DateTime(2020),
      lastDate: now,
      locale: const Locale('ar', 'EG'),
    );
    if (picked == null) return;
    setState(() {
      _range = 0;
      if (from) {
        _from = picked;
      } else {
        _to = picked;
      }
    });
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
                    _rangeChip('الكل', 0),
                    _rangeChip('الشهر ده', 1),
                    _rangeChip('آخر 3 شهور', 2),
                    _dateChip('من', _from, () => _pickDate(true)),
                    _dateChip('إلى', _to, () => _pickDate(false)),
                  ],
                ),
              ),
              if (_item != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 16, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_item!.name} · ${kBoxes.of(_itemPacks(rows))} · '
                          '${_itemValue(rows).grouped}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: palette.accent),
                        ),
                      ),
                      InkWell(
                        onTap: () => setState(() => _item = null),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child:
                              Icon(Icons.close, size: 16, color: palette.muted),
                        ),
                      ),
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
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.end,
                                    children: [
                                      Text('فاتورة #${invoice.invoiceCode}',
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
              constraints: const BoxConstraints(maxWidth: 210),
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
          ],
        ),
      ),
    );
  }

  Widget _rangeChip(String label, int value) {
    final palette = kPalette;
    final on = _range == value;
    return InkWell(
      onTap: () => setState(() {
        _range = value;
        _from = null;
        _to = null;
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

  Widget _dateChip(String label, DateTime? date, VoidCallback onTap) {
    final palette = kPalette;
    final on = date != null;
    return InkWell(
      onTap: onTap,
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
            Icon(Icons.event, size: 14, color: on ? palette.accent : palette.muted),
            const SizedBox(width: 4),
            Text(
              on ? '$label ${_shortDate(todayKey(date))}' : label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: on ? palette.accent : palette.muted),
            ),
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
