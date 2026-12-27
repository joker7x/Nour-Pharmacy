import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/arabic_counts.dart';
import '../../data/providers.dart';
import '../../data/revision.dart';
import '../../data/shop_stats.dart';
import '../../data/shift_number.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/demo_strip.dart';
import '../../widgets/nav.dart';

class _DaySummary {
  const _DaySummary({
    required this.total,
    required this.count,
    required this.tickets,
    required this.lowStock,
    required this.expiring,
    required this.items,
  });

  final Money total;
  final int count;
  final List<PosTicket> tickets;
  final int lowStock;
  final int expiring;
  final int items;

  Money get average => count == 0 ? Money.zero : Money(total.piasters ~/ count);
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late Future<_DaySummary> _summary;

  /// The shop's own name, the one he typed in الإعدادات.
  String _shop = 'صيدلية النور';

  /// The shift the shop is on. Home used to print a hard-coded 1 while
  /// الورديات said 13, and a drawer reconciled against the wrong shift number
  /// is a drawer he cannot trust.
  int _shift = 1;

  @override
  void initState() {
    super.initState();
    _summary = _load();
    _loadShopName();
    // A sale, a return or a void anywhere in the app changes these cards, and
    // this screen is usually still mounted behind them. Its own load is three
    // SQL counts and today's tickets — about forty milliseconds — so it can
    // afford to read again on every change.
    ref.listenManual(booksRevisionProvider, (_, __) {
      if (!mounted) return;
      setState(() {
        _summary = _load();
      });
    });
    // The name he saved in الإعدادات and the shift number change without a
    // sale, so they are not on the books counter. Two cheap reads - the
    // settings row and the last closed shift - not the day's tickets.
    ref.listenManual(headerRevisionProvider, (_, __) {
      if (!mounted) return;
      _loadShopName();
    });
  }

  Future<void> _loadShopName() async {
    // A file that will not open is the boot screen's story to tell, not the
    // header's: it throws there and gets a screen with a way out. Here the
    // name simply stays as it was instead of taking the counter down with it.
    Map<String, String> values;
    int shift;
    try {
      values = await ref.read(storeProvider).appSettings();
      shift = await shiftNumberFor(ref.read(storeProvider));
    } catch (_) {
      return;
    }
    if (!mounted) return;
    setState(() {
      // The name he saved, wherever he saved it: the shop's own name, and when
      // that is empty the one typed on the label screen — the same order the
      // printer uses, so the header, the sticker and the paper agree.
      final shopName = (values['shop_name'] ?? '').trim();
      final labelName = (values['label.pharmacy'] ?? '').trim();
      final chosen = shopName.isNotEmpty ? shopName : labelName;
      _shop = chosen.isEmpty ? 'صيدلية النور' : chosen;
      _shift = shift;
    });
  }

  Future<_DaySummary> _load() async {
    final store = ref.read(storeProvider);
    final now = DateTime.now();
    final tickets = liveTickets(await store.ticketsForDate(todayKey(now)));
    // Two counts, not the catalog and the whole ledger: this is the screen the
    // app opens on, and it may not wait for 14,000 rows to be decoded.
    final itemsInStock = await store.itemsInStockCount();
    final short = await store.shortageCount();
    final expiring = await store.expiringCount();
    final total = tickets.fold(
        Money.zero, (Money sum, PosTicket ticket) => sum + ticket.grandTotal);
    return _DaySummary(
      total: total,
      count: tickets.length,
      tickets: tickets,
      lowStock: short,
      expiring: expiring,
      // The same shelf المخزون opens on, from the same count.
      items: itemsInStock,
    );
  }

  void _reload() {
    setState(() {
      _summary = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Scaffold(
      bottomNavigationBar: const AppNavBar(active: 0),
      body: SafeArea(
        child: FutureBuilder<_DaySummary>(
          future: _summary,
          builder: (context, snapshot) {
            final s = snapshot.data;
            return Column(
              children: [
                if (kIsWeb) const DemoStrip(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Row(
                    children: [
                      // نواقص الأدوية is the page he opens most, so it is one
                      // tap from the first screen and not behind المزيد.
                      InkWell(
                        onTap: () => context.push('/shortages'),
                        borderRadius: BorderRadius.circular(Radii.pill),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: (s?.lowStock ?? 0) > 0
                                ? palette.hot
                                : palette.surface,
                            borderRadius: BorderRadius.circular(Radii.pill),
                            border: Border.all(color: palette.line),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.error_outline,
                                  size: 16,
                                  color: (s?.lowStock ?? 0) > 0
                                      ? palette.onHot
                                      : palette.ink),
                              const SizedBox(width: 6),
                              Text(
                                'نواقص'
                                '${(s?.lowStock ?? 0) > 0 ? ' ${s!.lowStock}' : ''}',
                                style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: (s?.lowStock ?? 0) > 0
                                        ? palette.onHot
                                        : palette.ink),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('$_shop · وردية رقم $_shift',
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
                      ),
                    ],
                  ),
                ),
                _Tiles(summary: s),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      SectionTitle('النهاردة',
                          trailing: const SizedBox.shrink()),
                      _TodayRow(
                        icon: Icons.error_outline,
                        title: 'نواقص محتاجة طلب',
                        note: 'تحت حد الطلب',
                        value: '${s?.lowStock ?? 0}',
                        alert: (s?.lowStock ?? 0) > 0,
                        onTap: () => context.push('/shortages'),
                      ),
                      _TodayRow(
                        icon: Icons.schedule,
                        title: 'بتنتهي خلال 30 يوم',
                        note: 'خلال 30 يوم',
                        value: '${s?.expiring ?? 0}',
                        alert: (s?.expiring ?? 0) > 0,
                        onTap: () => context.go('/more'),
                      ),
                      _TodayRow(
                        icon: Icons.payments_outlined,
                        title: 'مبيعات نقدية',
                        note:
                            'كل البيع كاش · ${s?.count ?? 0} ${invoicesWord(s?.count ?? 0)}',
                        value: (s?.total ?? Money.zero).grouped,
                        onTap: () => context.go('/invoices'),
                      ),
                      _TodayRow(
                        icon: Icons.receipt_long_outlined,
                        title: 'متوسط الفاتورة',
                        note: 'اليوم',
                        value: (s?.average ?? Money.zero).grouped,
                        onTap: () => context.go('/invoices'),
                        last: true,
                      ),
                      SectionTitle('آخر الفواتير',
                          trailing: Text('اليوم',
                              style: TextStyle(
                                  fontSize: 12, color: palette.accent))),
                      if ((s?.tickets ?? const []).isEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
                          child: Text('مفيش فواتير النهاردة',
                              style: TextStyle(
                                  fontSize: 13, color: palette.muted)),
                        ),
                      for (final ticket
                          in (s?.tickets ?? const <PosTicket>[]).take(5))
                        _TicketRow(ticket: ticket),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                        child: FilledButton(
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
}

class _Tiles extends StatelessWidget {
  const _Tiles({this.summary});

  final _DaySummary? summary;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      decoration: BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: palette.line),
        ),
      ),
      child: Row(
        children: [
          _tile(
              palette,
              'صافي مبيعات اليوم',
              (summary?.total ?? Money.zero).grouped,
              '${summary?.count ?? 0} ${invoicesWord(summary?.count ?? 0)}'),
          _tile(palette, 'أصناف بالمخزن', '${summary?.items ?? 0}',
              '${summary?.lowStock ?? 0} ناقص'),
          _tile(palette, 'متوسط الفاتورة',
              (summary?.average ?? Money.zero).grouped, 'اليوم'),
        ],
      ),
    );
  }

  Widget _tile(Palette palette, String label, String value, String hint) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          border: Border(
            right: BorderSide(color: palette.line),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: palette.muted)),
            const SizedBox(height: 2),
            Text(value,
                maxLines: 1,
                style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: palette.ink,
                    letterSpacing: -0.8)),
            Text(hint,
                maxLines: 1,
                style: TextStyle(fontSize: 9.5, color: palette.muted)),
          ],
        ),
      ),
    );
  }
}

class _TodayRow extends StatelessWidget {
  const _TodayRow({
    required this.icon,
    required this.title,
    required this.note,
    required this.value,
    required this.onTap,
    this.alert = false,
    this.last = false,
  });

  final IconData icon;
  final String title;
  final String note;
  final String value;
  final VoidCallback onTap;
  final bool alert;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: last ? Colors.transparent : palette.line),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: palette.tint,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 16, color: palette.ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                  Text(note,
                      style: TextStyle(fontSize: 10.5, color: palette.muted)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(value,
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: alert ? palette.danger : palette.ink,
                    letterSpacing: -0.4)),
            const SizedBox(width: 6),
            Icon(Icons.chevron_left, size: 18, color: palette.muted),
          ],
        ),
      ),
    );
  }
}

class _TicketRow extends StatelessWidget {
  const _TicketRow({required this.ticket});

  final PosTicket ticket;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: palette.line)),
      ),
      child: Row(
        children: [
          MoneyText(ticket.grandTotal, size: 15),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('فاتورة رقم ${ticket.ticketNumber}',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: palette.ink)),
              Text('${ticket.time} · كاش · ${kItems.of(ticket.lines.length)}',
                  style: TextStyle(fontSize: 10.5, color: palette.muted)),
            ],
          ),
        ],
      ),
    );
  }
}
