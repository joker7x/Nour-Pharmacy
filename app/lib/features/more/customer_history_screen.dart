import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/arabic_counts.dart';
import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart' show MoneyText;
import '../../widgets/sub_page.dart';
import '../../widgets/states.dart';

/// عميل واحد — what he bought, when, and for how much. A record, not an
/// account: every ticket here was paid in cash, so nothing is owed.
class CustomerHistoryScreen extends ConsumerStatefulWidget {
  const CustomerHistoryScreen({super.key, required this.customer});

  final Customer customer;

  @override
  ConsumerState<CustomerHistoryScreen> createState() =>
      _CustomerHistoryScreenState();
}

class _CustomerHistoryScreenState extends ConsumerState<CustomerHistoryScreen> {
  late Future<List<PosTicket>> _tickets;

  @override
  void initState() {
    super.initState();
    _tickets = _load();
  }

  Future<List<PosTicket>> _load() async {
    final store = ref.read(storeProvider);
    final name = widget.customer.name.trim();
    final rows = await store.ticketsMatching(query: name, limit: 500);
    // The search matches a name anywhere on a ticket; this page is only the
    // tickets that are actually his.
    return [
      for (final ticket in rows)
        if ((ticket.customerName ?? '').trim() == name) ticket
    ];
  }

  Future<void> _delete() async {
    final palette = kPalette;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: palette.surface,
        title: Text('حذف العميل؟',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: palette.ink)),
        content: Text(
          'الاسم هيتشال من دفتر العملاء. فواتيره القديمة تفضل في الأرشيف '
          'باسمه زي ما هي.',
          style: TextStyle(fontSize: 13, color: palette.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('رجوع',
                style: TextStyle(fontSize: 14, color: palette.ink)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('احذف',
                style: TextStyle(fontSize: 14, color: palette.danger)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ref.read(storeProvider).deleteCustomer(widget.customer.id);
    if (!mounted) return;
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return SubPage(
      title: widget.customer.name,
      subtitle: widget.customer.phone.isEmpty ? 'عميل' : widget.customer.phone,
      back: '/customers',
      extraActions: [
        IconButton(
          tooltip: 'حذف العميل',
          icon: Icon(Icons.delete_outline, size: 20, color: palette.danger),
          onPressed: _delete,
        ),
      ],
      body: FutureBuilder<List<PosTicket>>(
        future: _tickets,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
                child: CircularProgressIndicator(strokeWidth: 2));
          }
          final rows = snapshot.data ?? const <PosTicket>[];
          final total = rows.fold(
              Money.zero, (Money sum, PosTicket t) => sum + t.grandTotal);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: palette.tint,
                  borderRadius: BorderRadius.circular(Radii.field),
                ),
                child: Row(
                  children: [
                    Text(kInvoices.of(rows.length),
                        style: TextStyle(fontSize: 12, color: palette.muted)),
                    const Spacer(),
                    MoneyText(total, size: 15),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (rows.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'مفيش فواتير باسمه لسه',
                    reason: 'أول ما يشتري منك، فواتيره هتظهر هنا',
                  ),
                ),
              for (final ticket in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () => context.push('/receipt', extra: ticket),
                    borderRadius: BorderRadius.circular(Radii.field),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(Radii.field),
                        border: Border.all(color: palette.line),
                      ),
                      child: Row(
                        children: [
                          MoneyText(ticket.grandTotal, size: 14),
                          const Spacer(),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('فاتورة رقم ${ticket.ticketNumber}',
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: palette.ink)),
                              Text('${ticket.date} · ${ticket.time}',
                                  style: TextStyle(
                                      fontSize: 11, color: palette.muted)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
