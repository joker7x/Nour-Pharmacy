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
                                            'فاتورة #${ticket.ticketNumber}',
                                            style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w600,
                                                color: palette.ink)),
                                        Text(
                                          '${ticket.time} · كاش · ${kItems.of(ticket.lines.length)}',
                                          style: TextStyle(
                                              fontSize: 10.5,
                                              color: palette.muted),
                                        ),
                                      ],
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
