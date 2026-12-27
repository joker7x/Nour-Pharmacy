import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/arabic_counts.dart';
import '../../data/invoice_filter.dart';
import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/states.dart';
import '../../widgets/sub_page.dart';

/// حركة الصنف — every invoice the item was on, buying and selling, newest
/// first, with the four numbers he asks about an item at the counter: how many
/// times it sold, how many boxes went out, what it last sold for, what it last
/// cost, and when it moved last.
///
/// The rows are the invoices themselves, so a tap opens the invoice and he can
/// see the whole of it rather than the one line.
class ItemHistoryScreen extends ConsumerStatefulWidget {
  const ItemHistoryScreen({super.key, required this.item});

  final Item item;

  @override
  ConsumerState<ItemHistoryScreen> createState() => _ItemHistoryScreenState();
}

class _ItemHistoryScreenState extends ConsumerState<ItemHistoryScreen> {
  bool _loading = true;
  List<PosTicket> _sales = const [];
  List<PurchaseInvoice> _buys = const [];
  int _tab = 0; // 0 المبيعات، 1 المشتريات

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final store = ref.read(storeProvider);
    final sales = await store.ticketsWithItem(widget.item.id);
    final buys = await store.purchasesWithItem(widget.item.id);
    if (!mounted) return;
    setState(() {
      _sales = sales;
      _buys = buys;
      _loading = false;
    });
  }

  SaleLine? _lineOf(PosTicket ticket) {
    for (final line in ticket.lines) {
      if (line.itemId == widget.item.id) return line;
    }
    return null;
  }

  PurchaseLine? _buyLineOf(PurchaseInvoice invoice) {
    for (final line in invoice.lines) {
      if (line.itemId == widget.item.id) return line;
    }
    return null;
  }

  /// The sales that put boxes out of the shop: a return is not a sale.
  List<PosTicket> get _realSales => _sales
      .where((t) => t.type != 'return' && t.status != 'voided')
      .toList();

  List<PosTicket> get _returns =>
      _sales.where((t) => t.type == 'return' || t.status == 'returned').toList();

  int get _boxesSold {
    var boxes = 0;
    for (final ticket in _realSales) {
      final line = _lineOf(ticket);
      if (line == null) continue;
      boxes += line.packs;
    }
    return boxes;
  }

  Money? get _lastSalePrice {
    for (final ticket in _realSales) {
      final line = _lineOf(ticket);
      if (line != null) return line.salesPrice;
    }
    return null;
  }

  Money? get _lastBuyPrice {
    for (final invoice in _buys) {
      final line = _buyLineOf(invoice);
      if (line != null) return line.costPrice;
    }
    return null;
  }

  /// The day of the last thing that moved, sale or purchase.
  String get _lastMoved {
    String latest = '';
    DateTime? latestDay;
    for (final ticket in _sales) {
      final day = parseDay(ticket.date);
      if (day != null && (latestDay == null || day.isAfter(latestDay))) {
        latestDay = day;
        latest = ticket.date;
      }
    }
    for (final invoice in _buys) {
      final day = parseDay(invoice.invoiceDate);
      if (day != null && (latestDay == null || day.isAfter(latestDay))) {
        latestDay = day;
        latest = invoice.invoiceDate;
      }
    }
    return latest;
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final item = widget.item;
    return SubPage(
      title: 'حركة الصنف',
      subtitle: item.name,
      body: _loading
          // The page opens on the shape of what is coming: the stat card and
          // the list under it, not a spinner in the middle of nothing.
          ? const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: ListSkeleton(rows: 5, height: 54),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              children: [
                _card(palette, [
                  _stat(palette, 'اتبيع',
                      '${kTimes.of(_realSales.length)} · ${kBoxes.of(_boxesSold)}'),
                  _stat(
                      palette,
                      'آخر سعر بيع · ج.م',
                      _lastSalePrice == null
                          ? 'لسه ما اتباعش'
                          : _lastSalePrice!.grouped),
                  _stat(palette, 'اتشرى', kTimes.of(_buys.length)),
                  _stat(
                      palette,
                      'آخر سعر شراء',
                      _lastBuyPrice == null
                          ? 'لسه ما اتشراش'
                          : _lastBuyPrice!.grouped),
                  _stat(palette, 'آخر حركة',
                      _lastMoved.isEmpty ? 'مفيش حركة' : _lastMoved),
                  if (_returns.isNotEmpty)
                    _stat(palette, 'مرتجعات', kTimes.of(_returns.length)),
                  _stat(palette, 'الكود', item.itemCode),
                ]),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _tabChip(
                          palette, 'المبيعات (${_sales.length})', 0),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child:
                          _tabChip(palette, 'المشتريات (${_buys.length})', 1),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_tab == 0)
                  if (_sales.isEmpty)
                    _empty(palette, 'الصنف ده ما اتباعش ولا مرة')
                  else
                    for (final ticket in _sales)
                      _saleRow(palette, ticket)
                else if (_buys.isEmpty)
                  _empty(palette, 'الصنف ده ما اتشراش ولا مرة')
                else
                  for (final invoice in _buys) _buyRow(palette, invoice),
              ],
            ),
    );
  }

  Widget _card(Palette palette, List<Widget> children) => Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(Radii.field),
          border: Border.all(color: palette.line),
        ),
        child: Column(children: children),
      );

  Widget _stat(Palette palette, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: palette.muted)),
            const Spacer(),
            Text(value,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: palette.ink)),
          ],
        ),
      );

  Widget _tabChip(Palette palette, String label, int tab) {
    final on = _tab == tab;
    return InkWell(
      onTap: () => setState(() => _tab = tab),
      borderRadius: BorderRadius.circular(Radii.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? palette.tint : palette.surface,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(color: on ? palette.accent : palette.line),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                color: on ? palette.accent : palette.ink)),
      ),
    );
  }

  Widget _empty(Palette palette, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Center(
          child: Text(text,
              style: TextStyle(fontSize: 13, color: palette.muted)),
        ),
      );

  Widget _saleRow(Palette palette, PosTicket ticket) {
    final line = _lineOf(ticket);
    final returned = ticket.type == 'return' || ticket.status == 'returned';
    return InkWell(
      onTap: () => context.push('/receipt', extra: ticket),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(Radii.field),
          border: Border.all(color: palette.line),
        ),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line == null ? '' : '${line.packs}',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: returned ? palette.onHot : palette.ink)),
                Text(line == null ? '' : kBoxes.of(line.packs),
                    style: TextStyle(fontSize: 10, color: palette.muted)),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('فاتورة ${ticket.ticketNumber}',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: palette.ink)),
                  Text(
                    [
                      ticket.date,
                      ticket.time,
                      (ticket.customerName ?? '').isEmpty
                          ? 'عميل نقدي'
                          : ticket.customerName!,
                      if (returned) 'مرتجع',
                    ].join(' · '),
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: palette.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                MoneyText(line?.lineTotal ?? ticket.grandTotal, size: 13),
                Text(
                    line == null ? '' : '${line.salesPrice.grouped} للعلبة',
                    style: TextStyle(fontSize: 10, color: palette.muted)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buyRow(Palette palette, PurchaseInvoice invoice) {
    final line = _buyLineOf(invoice);
    return InkWell(
      onTap: () => context.push('/purchases', extra: invoice),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(Radii.field),
          border: Border.all(color: palette.line),
        ),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line == null ? '' : '${line.packs}',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: palette.ink)),
                Text(line == null ? '' : kBoxes.of(line.packs),
                    style: TextStyle(fontSize: 10, color: palette.muted)),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('فاتورة ${invoice.invoiceCode}',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: palette.ink)),
                  Text(
                    [invoice.invoiceDate, invoice.vendorName]
                        .where((s) => s.isNotEmpty)
                        .join(' · '),
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: palette.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                MoneyText(line?.lineTotal ?? invoice.grandTotal, size: 13),
                Text(
                    line == null ? '' : '${line.costPrice.grouped} للعلبة',
                    style: TextStyle(fontSize: 10, color: palette.muted)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

const kTimes = Counted(one: 'مرة', two: 'مرات', many: 'مرات');
const kBoxes = Counted(one: 'علبة', two: 'علبتين', many: 'علب');
