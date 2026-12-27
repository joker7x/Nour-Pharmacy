import '../../data/error_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import 'package:printing/printing.dart';

import '../../data/doc_barcode.dart';
import '../../features/receipt/receipt_pdf.dart';
import '../../features/receipt/receipt_png.dart';
import '../../data/invoice_filter.dart';
import '../../data/providers.dart';
import '../../data/revision.dart';
import 'filter_sheet.dart';
import '../../data/arabic_counts.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/nav.dart';
import '../../widgets/states.dart';

/// الفواتير — every ticket that was saved, newest first. Cash only: the only
/// payment label in the app is كاش, so the row never asks which method.
class InvoicesScreen extends ConsumerStatefulWidget {
  const InvoicesScreen({super.key, this.initialFilter});

  /// The filter the screen opens on. The counter opens it on the last week;
  /// a picture of an old stretch of days sets it here.
  final InvoiceFilter? initialFilter;

  @override
  ConsumerState<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends ConsumerState<InvoicesScreen> {
  /// The last thing this screen could not do, kept above the reel until he
  /// dismisses it.
  String? _notice;

  /// What he is looking at: a stretch of days, a number, a state, an item.
  late InvoiceFilter _filter = widget.initialFilter ?? const InvoiceFilter();

  /// The page he has reached, the count and the money behind it, and whether
  /// there is more to fetch. The list is a page of the archive, not the whole
  /// archive: forty-nine thousand rows cannot be built on a phone.
  List<PosTicket> _rows = const [];
  InvoiceSummary _summary = InvoiceSummary.empty;
  bool _loading = true;
  bool _more = false;
  bool _hasMore = false;

  /// True while this screen is the one writing: its own action already reloads
  /// and lands on its own invoice, and a second reload from the counter would
  /// fight it.
  bool _busy = false;

  static const int _page = 100;

  @override
  void initState() {
    super.initState();
    _reload();
    // The books changed somewhere else — a return from another screen, a sale
    // voided from the receipt — so this reads again. One page and one count,
    // not the whole archive, and never while this screen is mid-action.
    ref.listenManual(booksRevisionProvider, (_, __) {
      if (_busy || !mounted) return;
      // Stay on the invoice he is reading: a return puts a new ticket at the
      // top of the reel, and without this he would be moved off the invoice
      // that just changed.
      final here = _rows.isEmpty
          ? null
          : _rows[_index.clamp(0, _rows.length - 1)].id;
      _reload(focusId: here);
    });
  }

  /// The filter, done in the store: the header and the list come from the same
  /// WHERE, so the count can never disagree with what he sees.
  Future<void> _reload({String? focusId}) async {
    setState(() => _loading = true);
    final store = ref.read(storeProvider);
    final summary = await store.ticketsSummary(
      from: _filter.fromIso,
      to: _filter.toIso,
      query: _filter.query,
      status: _filter.status,
    );
    final rows = await store.ticketsMatching(
      from: _filter.fromIso,
      to: _filter.toIso,
      query: _filter.query,
      status: _filter.status,
      limit: _page,
    );
    if (!mounted) return;
    // A cancelled invoice stays in the reel, marked «ملغاة», exactly as the
    // dialog promises and as the header's own count already says. It used to
    // be filtered out here while the count still counted it: a reel one
    // invoice shorter than its own number, and a voided sale he could not
    // find again.
    final shown = rows;
    final saved =
        int.tryParse(await ref.read(storeProvider).syncValue(kWhereKey) ?? '') ??
            _where;
    _where = saved;
    // The ticket he was looking at, if it is still in the list: a return
    // inserts a new ticket at the top, so the saved position would otherwise
    // land him on a different invoice than the one he just acted on.
    final focus = focusId == null
        ? -1
        : shown.indexWhere((t) => t.id == focusId);
    final landed = shown.isEmpty
        ? 0
        : (focus >= 0 ? focus : _where.clamp(0, shown.length - 1));
    setState(() {
      _summary = summary;
      _rows = shown;
      _index = landed;
      _hasMore = rows.length == _page;
      _loading = false;
    });
    // He comes back to the ticket he was reading, not to the top of the reel.
    if (landed > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_pager.hasClients) return;
        _pager.jumpToPage(landed);
      });
    }
  }

  Future<void> _loadMore() async {
    if (_more || !_hasMore) return;
    setState(() => _more = true);
    final rows = await ref.read(storeProvider).ticketsMatching(
          from: _filter.fromIso,
          to: _filter.toIso,
          query: _filter.query,
          status: _filter.status,
          limit: _page,
          offset: _rows.length,
        );
    if (!mounted) return;
    setState(() {
      _rows = [..._rows, ...rows.where((t) => t.status != 'voided')];
      _hasMore = rows.length == _page;
      _more = false;
    });
  }

  Future<void> _openFilter() async {
    final picked = await showInvoiceFilter(context, filter: _filter);
    if (picked == null || !mounted) return;
    setState(() => _filter = picked);
    await _reload();
  }

  /// One tap puts the archive back to everything he has.
  Future<void> _clearFilter() async {
    setState(() => _filter = const InvoiceFilter());
    await _reload();
  }

  /// Where he stopped in the reel. It survives leaving the archive and coming
  /// back, and it survives the app closing: it is written to the shop's own
  /// settings, so a ticket he was reading is the ticket he lands on.
  static const String kWhereKey = 'invoices.reelIndex';
  static int _where = 0;

  int _index = 0;
  // Built where he left it, so the first frame is already his ticket.
  late final PageController _pager = PageController(initialPage: _where);

  /// The card of the page he is on, so صورة sends this ticket and not another.
  final GlobalKey _cardKey = GlobalKey();

  /// The filter that emptied the screen, in his words. Empty when nothing is
  /// filtering and the books are simply empty.
  String get _filterWords {
    final bits = <String>[];
    switch (_filter.period) {
      case InvoicePeriod.all:
        break;
      case InvoicePeriod.today:
        bits.add('النهاردة');
      case InvoicePeriod.week:
        bits.add('آخر أسبوع');
      case InvoicePeriod.month:
        bits.add('آخر شهر');
      case InvoicePeriod.thisMonth:
        bits.add('الشهر ده');
      case InvoicePeriod.custom:
        bits.add('فترة محددة');
    }
    final q = _filter.query.trim();
    if (q.isNotEmpty) bits.add('بحث «$q»');
    if (_filter.status != null) {
      bits.add(_filter.status == 'returned' ? 'المرتجعة' : 'المكتملة');
    }
    final vendor = (_filter.vendorName ?? '').trim();
    if (vendor.isNotEmpty) bits.add('المورد $vendor');
    return bits.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final tickets = _rows;
    final total = _summary.count;
    final current =
        tickets.isEmpty ? null : tickets[_index.clamp(0, tickets.length - 1)];
    return Scaffold(
      bottomNavigationBar: const AppNavBar(active: 1),
      body: SafeArea(
        child: _loading
            ? const ListSkeleton(rows: 6, height: 84)
            : tickets.isEmpty
                ? Column(
                    children: [
                      // The filter that emptied the screen stays on it, so the
                      // reason is visible and can be undone without hunting
                      // for the sheet that set it.
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: Row(
                          children: [
                            Text('الفواتير',
                                style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: palette.ink,
                                    letterSpacing: -0.5)),
                            const Spacer(),
                            OutlinedButton.icon(
                              onPressed: _openFilter,
                              icon: const Icon(Icons.tune_rounded, size: 16),
                              label: Text(
                                  _filterWords.isEmpty ? 'فلتر' : 'مفلتر',
                                  style: const TextStyle(fontSize: 12.5)),
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                side: BorderSide(color: palette.line),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: EmptyState(
                    icon: Icons.receipt_long_rounded,
                    title: 'مفيش فواتير هنا',
                    reason: _filterWords,
                    actionLabel: _filterWords.isEmpty ? 'بيع جديد' : 'امسح الفلتر',
                    onAction: _filterWords.isEmpty
                        ? () async {
                            await context.push('/sale');
                            _reload();
                          }
                        : () {
                            setState(() => _filter = const InvoiceFilter());
                            _reload();
                          },
                        ),
                      ),
                    ],
                  )
                : Stack(
                    children: [
                      Column(
                        children: [
                          if (_notice != null)
                            ErrorCard(
                              message: _notice!,
                              onRetry: () =>
                                  setState(() => _notice = null),
                            ),
                          // The filter stays visible while it is on: a sheet
                          // that closes and leaves no trace made the archive
                          // look empty for no reason.
                          if (_filterWords.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                              child: Row(
                                children: [
                                  InkWell(
                                    onTap: () {
                                      setState(() =>
                                          _filter = const InvoiceFilter());
                                      _reload();
                                    },
                                    borderRadius:
                                        BorderRadius.circular(Radii.pill),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: palette.hot,
                                        borderRadius:
                                            BorderRadius.circular(Radii.pill),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.close_rounded,
                                              size: 14,
                                              color: palette.onHot),
                                          const SizedBox(width: 6),
                                          Text(_filterWords,
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: palette.onHot)),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  TextButton.icon(
                                    onPressed: _openFilter,
                                    icon: const Icon(Icons.tune_rounded, size: 16),
                                    label: const Text('الفلتر',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                ],
                              ),
                            ),
                          Expanded(
                            child: PageView.builder(
                              controller: _pager,
                              scrollDirection: Axis.vertical,
                              itemCount: tickets.length,
                              onPageChanged: (i) {
                                _where = i;
                                ref
                                    .read(storeProvider)
                                    .setSyncValue(kWhereKey, '$i');
                                if (mounted) setState(() => _index = i);
                                if (i >= tickets.length - 5) _loadMore();
                              },
                              itemBuilder: (context, i) =>
                                  _reelPage(tickets[i], i, total),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                            child: _actionsRow(current),
                          ),
                        ],
                      ),
                      Positioned(
                        left: 10,
                        top: 60,
                        child: Column(
                          children: [
                            _wherePill('${groupDigits(_index + 1)} / '
                                '${groupDigits(total)}'),
                            const SizedBox(height: 12),
                            Icon(Icons.keyboard_arrow_up_rounded,
                                size: 18, color: palette.line),
                            const SizedBox(height: 4),
                            Container(
                                width: 3, height: 26, color: palette.accent),
                            const SizedBox(height: 4),
                            Icon(Icons.keyboard_arrow_down_rounded,
                                size: 18, color: palette.line),
                          ],
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _wherePill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: kPalette.ink.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Text(text,
            textDirection: TextDirection.ltr,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: kPalette.muted)),
      );

  /// One ticket, the whole of it, as a page of the reel.
  Widget _reelPage(PosTicket ticket, int index, int total) {
    final palette = kPalette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: InkWell(
                  onTap: () => Navigator.of(context).maybePop(),
                  borderRadius: BorderRadius.circular(22),
                  child: Center(
                    child: Icon(Icons.arrow_back_ios_new_rounded,
                        size: 17, color: palette.ink),
                  ),
                ),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('فاتورة ${ticket.ticketNumber}',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: palette.ink)),
                  Text('${_day(ticket)} · ${ticket.time}',
                      textDirection: TextDirection.ltr,
                      style:
                          TextStyle(fontSize: 11.5, color: palette.muted)),
                ],
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 44,
                height: 44,
                child: InkWell(
                  onTap: () => _actions(ticket),
                  borderRadius: BorderRadius.circular(22),
                  child: Center(
                    child:
                        Icon(Icons.more_vert_rounded, size: 20, color: palette.ink),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Center(
                    child: RepaintBoundary(
                      key: index == _index ? _cardKey : null,
                      child: _card(ticket),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(PosTicket ticket) {
    final palette = kPalette;
    final change = ticket.changeAmount;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: palette.line.withValues(alpha: 0.6)),
      ),
      child: Column(
        children: [
          Text(ticket.grandTotal.grouped,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                  color: palette.ink)),
          const SizedBox(height: 2),
          Text(
              ticket.type == 'return'
                  ? 'مرتجع نقدي'
                  : (change.isZero
                      ? 'مدفوع نقداً'
                      : 'مدفوع نقداً · الباقي ${change.grouped}'),
              textDirection: TextDirection.ltr,
              style: TextStyle(fontSize: 11.5, color: palette.muted)),
          if (ticket.status == 'voided' || ticket.status == 'returned')
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(ticket.status == 'voided' ? 'ملغاة' : 'مرتجعة',
                  style: TextStyle(fontSize: 11.5, color: palette.danger)),
            ),
          if (_matchedLabel(ticket) != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: palette.tint,
                  borderRadius: BorderRadius.circular(Radii.pill),
                ),
                child: Text(_matchedLabel(ticket)!,
                    style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: palette.accent)),
              ),
            ),
          const SizedBox(height: 14),
          Divider(height: 1, color: palette.line),
          const SizedBox(height: 10),
          for (final line in ticket.lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(line.name,
                            style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: palette.ink)),
                        Text(_lineQty(line),
                            style: TextStyle(
                                fontSize: 11, color: palette.muted)),
                      ],
                    ),
                  ),
                  Text(line.lineTotal.grouped,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Divider(height: 1, color: palette.line),
          const SizedBox(height: 10),
          Row(
            children: [
              Text('الإجمالي',
                  style: TextStyle(fontSize: 13, color: palette.muted)),
              const Spacer(),
              Text(ticket.grandTotal.grouped,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: palette.ink)),
            ],
          ),
        ],
      ),
    );
  }

  /// 25/12/2026, the way it is written on paper here.
  String _day(PosTicket ticket) {
    final at = DateTime.tryParse(ticket.createdAt);
    if (at == null) return ticket.date;
    final two = (int value) => value.toString().padLeft(2, '0');
    return '${two(at.day)}/${two(at.month)}/${at.year}';
  }

  /// `2 شريط · 8.75` — how it was sold, and what one of it costs.
  String _lineQty(SaleLine line) {
    final parts = <String>[];
    if (line.packs > 0) parts.add(kBoxes.of(line.packs));
    if (line.units > 0) parts.add('${line.units} شريط');
    final how = parts.join(' + ');
    if (how.isEmpty) return '';
    final each = line.packs > 0 ? line.salesPrice : line.unitPrice;
    return '${how} · ${each.grouped}';
  }

  Widget _actionsRow(PosTicket? ticket) {
    final palette = kPalette;
    Widget button(String label, IconData icon, VoidCallback? onPressed) =>
        Expanded(
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(Radii.button),
              border: Border.all(color: palette.line),
            ),
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(Radii.button),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 17, color: palette.ink),
                  const SizedBox(width: 6),
                  Text(label,
                      style: TextStyle(fontSize: 12.5, color: palette.ink)),
                ],
              ),
            ),
          ),
        );
    return Row(
      children: [
        button('طباعة', Icons.print_rounded,
            ticket == null ? null : () => _printTicket(ticket)),
        const SizedBox(width: 8),
        button('مشاركة', Icons.ios_share_rounded,
            ticket == null ? null : () => _shareTicket(ticket)),
        const SizedBox(width: 8),
        button('صورة', Icons.image_rounded,
            ticket == null ? null : () => _shareTicketImage(ticket)),
      ],
    );
  }

  /// The shop's own name and number, the ones he typed in الإعدادات.
  Future<Map<String, String>> _shopValues() async {
    final values = await ref.read(storeProvider).appSettings();
    return {
      'name': values['shop_name'] ?? 'الصيدلية',
      'phone': values['shop_phone'] ?? '',
    };
  }

  Future<void> _printTicket(PosTicket ticket) async {
    final values = await _shopValues();
    final barcode = DocBarcode.decode(values['barcode.receipt']);
    final bytes = await receiptPdf(
      ticket,
      pharmacy: values['name']!,
      phone: values['phone']!,
      barcode: barcode,
      oversold: const <int>{},
    );
    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: 'receipt-${ticket.ticketNumber}',
    );
  }

  Future<void> _shareTicket(PosTicket ticket) async {
    final values = await _shopValues();
    final barcode = DocBarcode.decode(values['barcode.receipt']);
    final bytes = await receiptPdf(
      ticket,
      pharmacy: values['name']!,
      phone: values['phone']!,
      barcode: barcode,
      oversold: const <int>{},
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'receipt-${ticket.ticketNumber}.pdf',
    );
  }

  Future<void> _shareTicketImage(PosTicket ticket) async {
    try {
      final file = await captureReceiptPng(_cardKey);
      await ReceiptSharer().shareImage(
        file.path,
        text:
            'فاتورة رقم ${ticket.ticketNumber} · ${ticket.grandTotal.grouped}',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _notice = 'ماحصلش المشاركة — ${plainError(error)}');
    }
  }

  /// What the search matched on this row, or null when he is not searching.
  String? _matchedLabel(PosTicket ticket) {
    switch (_filter.matchOf(ticket)) {
      case InvoiceMatch.number:
        return 'مطابقة رقم الفاتورة';
      case InvoiceMatch.party:
        return 'مطابقة اسم العميل';
      case InvoiceMatch.item:
        return 'مطابقة صنف في الفاتورة';
      case InvoiceMatch.none:
        return null;
    }
  }

  Future<void> _actions(PosTicket ticket) async {
    final palette = kPalette;
    final isReturn = ticket.type == 'return';
    // A returned or voided ticket cannot come back a second time: the row says
    // why instead of offering a button that would fail.
    final done = ticket.status == 'returned'
        ? 'مرتجعة خلاص'
        : ticket.status == 'voided'
            ? 'ملغاة خلاص'
            : null;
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
                  Text('فاتورة رقم ${ticket.ticketNumber}',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                  const Spacer(),
                  MoneyText(ticket.grandTotal, size: 14),
                ],
              ),
            ),
            _sheetRow(sheetContext, 'فلتر الأرشيف', 'filter'),
            if (_filter.narrowed > 0)
              _sheetRow(sheetContext, 'مسح الفلتر', 'clear_filter'),
            if (!isReturn) _sheetRow(sheetContext, 'تعديل الفاتورة', 'edit'),
            if (!isReturn)
              _sheetRow(
                  sheetContext, 'اسم العميل على الفاتورة', 'edit_customer'),
            if (!isReturn && done == null)
              _sheetRow(sheetContext, 'مرتجع', 'return'),
            if (!isReturn && done == null)
              _sheetRow(sheetContext, 'إلغاء الفاتورة', 'void'),
            if (done != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 8),
                child: Row(
                  children: [
                    Text(done,
                        style: TextStyle(fontSize: 12.5, color: palette.muted)),
                  ],
                ),
              ),
            _sheetRow(sheetContext, 'رجوع', 'cancel'),
          ],
        ),
      ),
    );
    if (!mounted || choice == null || choice == 'cancel') return;
    switch (choice) {
      case 'filter':
        await _openFilter();
      case 'clear_filter':
        await _clearFilter();
      case 'edit':
        await context.push('/sale', extra: ticket);
        if (!mounted) return;
        _reload(focusId: ticket.id);
      case 'edit_customer':
        await _nameCustomer(ticket);
      case 'return':
        await _returnTicket(ticket);
      case 'void':
        await _voidTicket(ticket);
    }
  }

  Widget _sheetRow(BuildContext context, String label, String value) {
    final palette = kPalette;
    final danger = value == 'void';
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
                color: danger ? palette.danger : palette.ink)),
      ),
    );
  }

  Future<void> _nameCustomer(PosTicket ticket) async {
    final name = TextEditingController(text: ticket.customerName ?? '');
    final phone = TextEditingController(text: ticket.customerPhone ?? '');
    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kPalette.surface,
        title: Text('اسم العميل',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: kPalette.ink)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              autofocus: true,
              textAlign: TextAlign.end,
              decoration: const InputDecoration(hintText: 'الاسم'),
            ),
            TextField(
              controller: phone,
              textAlign: TextAlign.end,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(hintText: 'التليفون (اختياري)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('رجوع',
                style: TextStyle(fontSize: 14, color: kPalette.ink)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('حفظ',
                style: TextStyle(fontSize: 14, color: kPalette.accent)),
          ),
        ],
      ),
    );
    if (save != true || !mounted) {
      name.dispose();
      phone.dispose();
      return;
    }
    await ref.read(nameTicketCustomerProvider)(
      ticket.id,
      name: name.text,
      phone: phone.text,
    );
    name.dispose();
    phone.dispose();
    if (!mounted) return;
    _reload();
  }

  Future<void> _voidTicket(PosTicket ticket) async {
    final ok = await _confirm(
      'إلغاء فاتورة رقم ${ticket.ticketNumber}؟',
      'البضاعة ترجع للمخزن والفاتورة تفضل في الأرشيف مكتوب عليها ملغاة.',
    );
    if (!ok || !mounted) return;
    await ref.read(voidSaleProvider)(ticket.id);
    if (!mounted) return;
    // A cancelled invoice stays in the archive marked «ملغاة», and he should
    // be looking at it, not at the top of the reel.
    _reload(focusId: ticket.id);
  }

  Future<void> _returnTicket(PosTicket ticket) async {
    final ok = await _confirm(
      'مرتجع فاتورة رقم ${ticket.ticketNumber}؟',
      'البضاعة ترجع للمخزن والمبلغ ${ticket.grandTotal.grouped} يتسجل مرتجع على اليوم.',
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(returnSaleProvider)(ticket.id);
    } on StateError {
      if (!mounted) return;
      setState(() =>
          _notice = 'الفاتورة دي مرتجعة قبل كده — مفيش حاجة اتغيرت');
      _reload(focusId: ticket.id);
      return;
    }
    if (!mounted) return;
    _reload(focusId: ticket.id);
  }

  Future<bool> _confirm(String title, String body) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kPalette.surface,
        title: Text(title,
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: kPalette.ink)),
        content:
            Text(body, style: TextStyle(fontSize: 13, color: kPalette.muted)),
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
}
