import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';

class _DaySummary {
  const _DaySummary({
    required this.total,
    required this.count,
    required this.tickets,
    required this.lowStock,
    required this.expiring,
  });

  final Money total;
  final int count;
  final List<PosTicket> tickets;
  final int lowStock;
  final int expiring;

  Money get average => count == 0 ? Money.zero : Money(total.piasters ~/ count);
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late Future<_DaySummary> _summary;

  @override
  void initState() {
    super.initState();
    _summary = _load();
  }

  Future<_DaySummary> _load() async {
    final store = ref.read(storeProvider);
    final now = DateTime.now();
    final tickets = await store.ticketsForDate(todayKey(now));
    final items = await store.allItems();
    final total = tickets.fold(
        Money.zero, (Money sum, PosTicket ticket) => sum + ticket.grandTotal);
    return _DaySummary(
      total: total,
      count: tickets.length,
      tickets: tickets,
      lowStock: items.where((item) => item.isBelowMin).length,
      expiring: items
          .where((item) => daysToExpiry(item.expiryDate, now) <= 30)
          .length,
    );
  }

  void _reload() => setState(() => _summary = _load());

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<_DaySummary>(
          future: _summary,
          builder: (context, snapshot) {
            final summary = snapshot.data;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: Row(
                    children: [
                      Icon(Icons.notifications_none, color: palette.ink),
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('صيدلية النور',
                              style: TextStyle(
                                  fontSize: 12, color: palette.muted)),
                          Text(
                            arabicDate(DateTime.now()),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: palette.ink,
                              letterSpacing: -0.6,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                    children: [
                      Panel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: Text('صافي مبيعات اليوم',
                                  style: TextStyle(
                                      fontSize: 12, color: palette.muted)),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                MoneyText(summary?.total ?? Money.zero,
                                    size: 34, weight: FontWeight.w700),
                                const SizedBox(width: 6),
                                Text('ج.م',
                                    style: TextStyle(
                                        fontSize: 12, color: palette.muted)),
                              ],
                            ),
                            const Divider(height: 20),
                            Row(
                              children: [
                                _split('فواتير', '${summary?.count ?? 0}'),
                                _split('متوسط الفاتورة',
                                    (summary?.average ?? Money.zero).grouped),
                                _split('مرتجعات', Money.zero.grouped),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _Tile(
                              label: 'نواقص',
                              value: '${summary?.lowStock ?? 0}',
                              hint: 'تحت حد الطلب',
                              color: palette.warn,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _Tile(
                              label: 'صلاحية قريبة',
                              value: '${summary?.expiring ?? 0}',
                              hint: 'خلال 30 يوم',
                              color: palette.danger,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SectionTitle('آخر الفواتير',
                          trailing: Text('اليوم',
                              style: TextStyle(
                                  fontSize: 12, color: palette.muted))),
                      Panel(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            if ((summary?.tickets ?? const []).isEmpty)
                              Padding(
                                padding: const EdgeInsets.all(18),
                                child: Text('مفيش فواتير النهاردة',
                                    style: TextStyle(
                                        fontSize: 13, color: palette.muted)),
                              ),
                            for (final ticket
                                in (summary?.tickets ?? const <PosTicket>[])
                                    .take(5))
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: ticket ==
                                              (summary?.tickets ?? const [])
                                                  .take(5)
                                                  .last
                                          ? Colors.transparent
                                          : palette.line,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    MoneyText(ticket.grandTotal, size: 15),
                                    const Spacer(),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text('فاتورة #${ticket.ticketNumber}',
                                            style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: palette.ink)),
                                        Text(
                                          '${ticket.time} · ${ticket.lines.length} أصناف',
                                          style: TextStyle(
                                              fontSize: 11,
                                              color: palette.muted),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: () async {
                          await context.push('/sale');
                          _reload();
                        },
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.shopping_cart_outlined, size: 18),
                            SizedBox(width: 8),
                            Text('بيع جديد'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: () async {
                          await context.push('/purchase');
                          _reload();
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          side: BorderSide(color: palette.line),
                          foregroundColor: palette.ink,
                        ),
                        child: const Text('فاتورة مورد'),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _split(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(label,
              style: TextStyle(fontSize: 11, color: kPalette.muted)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: kPalette.ink)),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.value,
    required this.hint,
    required this.color,
  });

  final String label;
  final String value;
  final String hint;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(fontSize: 12, color: kPalette.muted)),
          Text(value,
              style: TextStyle(
                  fontSize: 24, fontWeight: FontWeight.w700, color: color)),
          Text(hint, style: TextStyle(fontSize: 11, color: color)),
        ],
      ),
    );
  }
}
