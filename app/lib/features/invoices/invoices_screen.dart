import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/arabic_counts.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/nav.dart';

/// الفواتير — every ticket that was saved, newest first. Cash only: the only
/// payment label in the app is كاش, so the row never asks which method.
class InvoicesScreen extends ConsumerStatefulWidget {
  const InvoicesScreen({super.key});

  @override
  ConsumerState<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends ConsumerState<InvoicesScreen> {
  late Future<List<PosTicket>> _tickets;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _tickets = _load();
  }

  /// The week and the month come from the same store call per day, so the
  /// totals on this screen are the tickets that were really saved.
  Future<List<PosTicket>> _load() async {
    final store = ref.read(storeProvider);
    final now = DateTime.now();
    final days = _tab == 0 ? 1 : (_tab == 1 ? 7 : 30);
    final all = <PosTicket>[];
    for (var i = 0; i < days; i++) {
      final day = now.subtract(Duration(days: i));
      all.addAll(await store.ticketsForDate(todayKey(day)));
    }
    // A voided ticket stays in the archive but is not part of the day's money.
    all.removeWhere((ticket) => ticket.status == 'voided');
    all.sort((a, b) => b.ticketNumber.compareTo(a.ticketNumber));
    return all;
  }

  void _pick(int tab) => setState(() {
        _tab = tab;
        _tickets = _load();
      });

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Scaffold(
      bottomNavigationBar: const AppNavBar(active: 1),
      body: SafeArea(
        child: FutureBuilder<List<PosTicket>>(
          future: _tickets,
          builder: (context, snapshot) {
            final tickets = snapshot.data ?? const <PosTicket>[];
            final total = tickets.fold(
                Money.zero, (Money sum, PosTicket t) => sum + t.grandTotal);
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Row(
                    children: [
                      Icon(Icons.filter_list, size: 22, color: palette.ink),
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${tickets.length} ${invoicesWord(tickets.length)} · ${total.grouped}',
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
                  decoration: BoxDecoration(
                    border: Border.symmetric(
                        horizontal: BorderSide(color: palette.line)),
                  ),
                  child: Row(
                    children: [
                      _tabButton('اليوم', 0),
                      _tabButton('هذا الأسبوع', 1),
                      _tabButton('الكل', 2),
                    ],
                  ),
                ),
                Expanded(
                  child: tickets.isEmpty
                      ? Center(
                          child: Text('مفيش فواتير في الفترة دي',
                              style: TextStyle(
                                  fontSize: 13, color: palette.muted)),
                        )
                      : ListView.separated(
                          padding: EdgeInsets.zero,
                          itemCount: tickets.length,
                          separatorBuilder: (_, __) =>
                              Divider(height: 1, color: palette.line),
                          itemBuilder: (context, i) {
                            final ticket = tickets[i];
                            return InkWell(
                              onTap: () => context.push('/receipt',
                                  extra: ticket),
                              onLongPress: () => _actions(ticket),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 12),
                                child: Row(
                                  children: [
                                    MoneyText(ticket.grandTotal, size: 15),
                                    const Spacer(),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                            'فاتورة رقم ${ticket.ticketNumber}',
                                            style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w600,
                                                color: palette.ink)),
                                        Text(
                                          _subtitle(ticket),
                                          style: TextStyle(
                                              fontSize: 10.5,
                                              color: palette.muted),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 4),
                                    InkWell(
                                      onTap: () => _actions(ticket),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4, vertical: 6),
                                        child: Icon(Icons.more_vert,
                                            size: 18, color: palette.muted),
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
            );
          },
        ),
      ),
    );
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
              _sheetRow(sheetContext, 'اسم العميل على الفاتورة', 'edit_customer'),
            if (!isReturn) _sheetRow(sheetContext, 'مرتجع', 'return'),
            if (!isReturn) _sheetRow(sheetContext, 'إلغاء الفاتورة', 'void'),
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
        setState(() => _tickets = _load());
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
    setState(() => _tickets = _load());
  }

  Future<void> _voidTicket(PosTicket ticket) async {
    final ok = await _confirm(
      'إلغاء فاتورة رقم ${ticket.ticketNumber}؟',
      'البضاعة ترجع للمخزن والفاتورة تفضل في الأرشيف مكتوب عليها ملغاة.',
    );
    if (!ok || !mounted) return;
    await ref.read(voidSaleProvider)(ticket.id);
    if (!mounted) return;
    setState(() => _tickets = _load());
  }

  Future<void> _returnTicket(PosTicket ticket) async {
    final ok = await _confirm(
      'مرتجع فاتورة رقم ${ticket.ticketNumber}؟',
      'البضاعة ترجع للمخزن والمبلغ ${ticket.grandTotal.grouped} يتسجل مرتجع على اليوم.',
    );
    if (!ok || !mounted) return;
    await ref.read(returnSaleProvider)(ticket.id);
    if (!mounted) return;
    setState(() => _tickets = _load());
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
        content: Text(body,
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

  Widget _tabButton(String label, int index) {
    final palette = kPalette;
    final on = _tab == index;
    return Expanded(
      child: InkWell(
        onTap: () => _pick(index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                  color: on ? palette.accent : Colors.transparent, width: 2),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: on ? FontWeight.w700 : FontWeight.w600,
              color: on ? palette.ink : palette.muted,
            ),
          ),
        ),
      ),
    );
  }
}
