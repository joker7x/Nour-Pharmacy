import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/invoice_filter.dart';
import '../../data/providers.dart';
import 'filter_sheet.dart';
import '../../data/arabic_counts.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/nav.dart';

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

  static const int _page = 100;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  /// The filter, done in the store: the header and the list come from the same
  /// WHERE, so the count can never disagree with what he sees.
  Future<void> _reload() async {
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
    final shown = rows.where((t) => t.status != 'voided').toList();
    setState(() {
      _summary = summary;
      _rows = shown;
      _hasMore = rows.length == _page;
      _loading = false;
    });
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

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Scaffold(
      bottomNavigationBar: const AppNavBar(active: 1),
      body: SafeArea(
        child: Builder(
          builder: (context) {
            final tickets = _rows;
            final total = _summary.total;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: _openFilter,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Row(
                            children: [
                              Icon(Icons.filter_list,
                                  size: 22,
                                  color: _filter.narrowed > 0
                                      ? palette.accent
                                      : palette.ink),
                              const SizedBox(width: 4),
                              Text(
                                  _filter.narrowed > 0
                                      ? 'فلتر ${_filter.narrowed}'
                                      : 'فلتر',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _filter.narrowed > 0
                                          ? palette.accent
                                          : palette.ink)),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                              '${groupDigits(_summary.count)} ${invoicesWord(_summary.count)} · ${total.grouped}',
                              style: TextStyle(
                                  fontSize: 12, color: palette.muted)),
                          Text('الفواتير والأرشيف',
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    border: Border.symmetric(
                        horizontal: BorderSide(color: palette.line)),
                  ),
                  child: Row(
                    children: [
                      Text(_filter.periodLabel,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: palette.ink)),
                      if (_filter.status != null) ...[
                        const SizedBox(width: 8),
                        Text(_filter.status == 'returned' ? 'مرتجعة' : 'مكتملة',
                            style:
                                TextStyle(fontSize: 12, color: palette.muted)),
                      ],
                      if (_filter.narrowed > 0) ...[
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: _clearFilter,
                          borderRadius: BorderRadius.circular(Radii.pill),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            child: Row(
                              children: [
                                Icon(Icons.close,
                                    size: 13, color: palette.onHot),
                                const SizedBox(width: 2),
                                Text('مسح',
                                    style: TextStyle(
                                        fontSize: 11, color: palette.onHot)),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const Spacer(),
                      Text(
                          _filter.narrowed == 0
                              ? 'كل الفواتير من غير فلتر'
                              : 'الفلتر شغّال على الفواتير اللي تحت',
                          style:
                              TextStyle(fontSize: 10.5, color: palette.muted)),
                    ],
                  ),
                ),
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
                      : tickets.isEmpty
                          ? Center(
                              child: Text('مفيش فواتير في الفترة دي',
                                  style: TextStyle(
                                      fontSize: 13, color: palette.muted)),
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
                                itemCount: tickets.length + (_hasMore ? 1 : 0),
                                separatorBuilder: (_, __) =>
                                    Divider(height: 1, color: palette.line),
                                itemBuilder: (context, i) {
                                  if (i >= tickets.length) {
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 14),
                                      child: Center(
                                        child: Text(
                                            _more
                                                ? 'بيجيب الباقي…'
                                                : 'لسه فيه ${_summary.count - tickets.length} فاتورة — اسحب لتحت',
                                            style: TextStyle(
                                                fontSize: 11.5,
                                                color: palette.muted)),
                                      ),
                                    );
                                  }
                                  final ticket = tickets[i];
                                  return InkWell(
                                    onTap: () =>
                                        context.push('/receipt', extra: ticket),
                                    onLongPress: () => _actions(ticket),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 20, vertical: 12),
                                      child: Row(
                                        children: [
                                          MoneyText(ticket.grandTotal,
                                              size: 15),
                                          const Spacer(),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                  'فاتورة رقم ${ticket.ticketNumber}',
                                                  style: TextStyle(
                                                      fontSize: 13.5,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: palette.ink)),
                                              Text(
                                                _subtitle(ticket),
                                                style: TextStyle(
                                                    fontSize: 10.5,
                                                    color: palette.muted),
                                              ),
                                              // Why this row is here, when he searched:
                                              // the number, the name on it, or an
                                              // item inside it.
                                              if (_matchedLabel(ticket) != null)
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          top: 2),
                                                  child: Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 6,
                                                        vertical: 1),
                                                    decoration: BoxDecoration(
                                                      color: palette.tint,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              Radii.pill),
                                                    ),
                                                    child: Text(
                                                      _matchedLabel(ticket)!,
                                                      style: TextStyle(
                                                          fontSize: 9.5,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color:
                                                              palette.accent),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(width: 4),
                                          // The dot is the same dot, the
                                          // target is a fingertip: 44 square,
                                          // and held in from the screen edge.
                                          // A control a thumb cannot land on
                                          // is a control that is not there.
                                          SizedBox(
                                            width: 44,
                                            height: 44,
                                            child: InkWell(
                                              onTap: () => _actions(ticket),
                                              borderRadius:
                                                  BorderRadius.circular(22),
                                              child: Center(
                                                child: Icon(Icons.more_vert,
                                                    size: 18,
                                                    color: palette.muted),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                ),
              ],
            );
          },
        ),
      ),
    );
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

  /// `11:20 · كاش · 3 أصناف`, with the state spelled out when the ticket is
  /// not a plain sale.
  String _subtitle(PosTicket ticket) {
    final state = switch (ticket.status) {
      'voided' => ' · ملغاة',
      'returned' => ' · مرتجعة',
      _ => ticket.type == 'return' ? ' · مرتجع' : '',
    };
    return '${ticket.time} · كاش · ${kItems.of(ticket.lines.length)}$state';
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
      case 'edit':
        await context.push('/sale', extra: ticket);
        if (!mounted) return;
        _reload();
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
    _reload();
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الفاتورة دي مرتجعة قبل كده')),
      );
      _reload();
      return;
    }
    if (!mounted) return;
    _reload();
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
