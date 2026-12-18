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
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _rangeChip('الكل', 0),
                    const SizedBox(width: 8),
                    _rangeChip('الشهر ده', 1),
                    const SizedBox(width: 8),
                    _rangeChip('آخر 3 شهور', 2),
                    const SizedBox(width: 8),
                    _dateChip('من', _from, () => _pickDate(true)),
                    const SizedBox(width: 8),
                    _dateChip('إلى', _to, () => _pickDate(false)),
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
