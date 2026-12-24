import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/arabic_counts.dart';
import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart' show MoneyText;
import '../../widgets/sub_page.dart';

/// المرتجعات — every ticket a customer brought back, newest first, with what
/// came out of the drawer. The same rows the archive shows marked مرتجع,
/// gathered in one place so he can see what came back without hunting for it.
class ReturnsScreen extends ConsumerStatefulWidget {
  const ReturnsScreen({super.key});

  @override
  ConsumerState<ReturnsScreen> createState() => _ReturnsScreenState();
}

class _ReturnsScreenState extends ConsumerState<ReturnsScreen> {
  late Future<List<PosTicket>> _rows;

  @override
  void initState() {
    super.initState();
    _rows = _load();
  }

  Future<List<PosTicket>> _load() async {
    final store = ref.read(storeProvider);
    return store.ticketsMatching(type: 'return', limit: 500);
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return SubPage(
      title: 'المرتجعات',
      subtitle: 'اللي رجع من العملاء',
      back: '/more',
      body: FutureBuilder<List<PosTicket>>(
        future: _rows,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
                child: CircularProgressIndicator(strokeWidth: 2));
          }
          final rows = snapshot.data ?? const <PosTicket>[];
          if (rows.isEmpty) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
              child: Column(
                children: [
                  Icon(Icons.undo, size: 34, color: palette.line),
                  const SizedBox(height: 10),
                  Text('مفيش مرتجعات لسه',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                  const SizedBox(height: 4),
                  Text(
                    'لما ترجّع فاتورة من الأرشيف، هتلاقيها هنا باللي خرج من الدرج.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12, color: palette.muted, height: 1.5),
                  ),
                ],
              ),
            );
          }
          final total = rows.fold(
              Money.zero, (Money sum, PosTicket t) => sum + t.grandTotal);
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            itemCount: rows.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: palette.tint,
                    borderRadius: BorderRadius.circular(Radii.field),
                  ),
                  child: Row(
                    children: [
                      Text(kInvoices.of(rows.length),
                          style:
                              TextStyle(fontSize: 12, color: palette.muted)),
                      const Spacer(),
                      MoneyText(total, size: 15),
                    ],
                  ),
                );
              }
              final ticket = rows[index - 1];
              return InkWell(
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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('#${ticket.ticketNumber}',
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: palette.ink)),
                            const SizedBox(height: 2),
                            Text(
                              '${ticket.date} · ${ticket.time} · '
                              '${ticket.lines.length} صنف',
                              style: TextStyle(
                                  fontSize: 11.5, color: palette.muted),
                            ),
                            if ((ticket.customerName ?? '').isNotEmpty)
                              Text(ticket.customerName!,
                                  style: TextStyle(
                                      fontSize: 11.5, color: palette.muted)),
                          ],
                        ),
                      ),
                      MoneyText(ticket.grandTotal, size: 14),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
