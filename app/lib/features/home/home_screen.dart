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
import '../../widgets/states.dart';

class _DaySummary {
  const _DaySummary({
    required this.total,
    required this.count,
    required this.tickets,
    required this.lowStock,
    required this.expiring,
    required this.items,
    this.yesterday,
  });

  final Money total;
  final int count;
  final List<PosTicket> tickets;
  final int lowStock;
  final int expiring;
  final int items;

  /// Yesterday's takings, when there were any. Null on a shop that did not
  /// trade yesterday, so the screen says nothing rather than showing a rise
  /// from nothing.
  final Money? yesterday;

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
  String _shop = 'الصيدلية';

  /// Why the last sync did not land, in the app's own words. Null when the
  /// last one went through.
  String? _syncIssue;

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
      _shop = chosen.isEmpty ? 'الصيدلية' : chosen;
      _shift = shift;
      // The last sync that did not land, if it did not. It stays on the
      // screen as a strip until a sync succeeds, instead of a bar at the
      // bottom that is gone before he looks.
      final failure = (values['sync.push.error'] ?? '').trim();
      _syncIssue = failure.isEmpty ? null : failure;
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
    // Yesterday, for one honest line under the figure: a day that is up or
    // down against the day before is what he actually wants to know.
    final yesterdayRows =
        await store.ticketsForDate(todayKey(now.subtract(const Duration(days: 1))));
    final yesterday = liveTickets(yesterdayRows).fold(
        Money.zero, (Money sum, PosTicket ticket) => sum + ticket.grandTotal);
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
      yesterday: yesterday.isZero ? null : yesterday,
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
                if (_syncIssue != null)
                  StatusStrip(
                    message: 'آخر مزامنة مشيتش — البيع شغال عادي، واللي بتبيعه محفوظ على الموبايل',
                    actionLabel: 'شوف المزامنة',
                    onAction: () => context.push('/sync'),
                  ),
                if (kIsWeb) const DemoStrip(),
                // The mark, not his shop's name: the name under it is still
                // whatever he typed in الإعدادات.
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Image.asset(
                      'assets/branding/wordmark.png',
                      height: 22,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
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
                              Icon(Icons.error_rounded,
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
                _Money(summary: s),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      // What wants him now, first: the two counts that mean
                      // work to do. The day's money and its average are on the
                      // tiles above - the same numbers twice made the screen
                      // read as a report instead of a counter.
                      SectionTitle('محتاج تصرف',
                          trailing: const SizedBox.shrink()),
                      _TodayRow(
                        icon: Icons.error_rounded,
                        title: 'نواقص محتاجة طلب',
                        note: 'تحت حد الطلب',
                        value: '${s?.lowStock ?? 0}',
                        alert: (s?.lowStock ?? 0) > 0,
                        onTap: () => context.push('/shortages'),
                      ),
                      _TodayRow(
                        icon: Icons.schedule_rounded,
                        title: 'بتنتهي خلال 30 يوم',
                        note: 'خلال 30 يوم',
                        value: '${s?.expiring ?? 0}',
                        alert: (s?.expiring ?? 0) > 0,
                        onTap: () => context.go('/more'),
                        last: true,
                      ),
                      SectionTitle('آخر الفواتير',
                          trailing: Text('اليوم',
                              style: TextStyle(
                                  fontSize: 12, color: palette.muted))),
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
                    ],
                  ),
                ),
                // The till is one tap from anywhere on this screen and it
                // never scrolls away: the action is pinned under the list, so
                // the screen has no dead space above a button he has to hunt
                // for after scrolling.
                _SellBar(
                  onSell: () async {
                    await context.push('/sale');
                    _reload();
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The day in one number. The three tiles that used to sit here said the
/// same thing three ways - the net, the count and the average - and the list
/// under them said two of them again. What is left is the figure he actually
/// watches, and one thin line that says how it was made.
class _Money extends StatelessWidget {
  const _Money({this.summary});

  final _DaySummary? summary;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final total = summary?.total ?? Money.zero;
    final count = summary?.count ?? 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: palette.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('صافي مبيعات اليوم',
              style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: palette.muted)),
          const SizedBox(height: 2),
          Text(
            total.grouped,
            maxLines: 1,
            style: TextStyle(
                fontSize: 38,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: palette.ink,
                letterSpacing: -1.4),
          ),
          const SizedBox(height: 8),
          // One line, not a bar of invented categories: every sale this till
          // takes is cash, and the count is what tells him how the day went.
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: count > 0 ? palette.accent : palette.line,
              borderRadius: BorderRadius.circular(Radii.pill),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text('كل البيع كاش',
                  style: TextStyle(fontSize: 11, color: palette.muted)),
              const Spacer(),
              Text('$count ${invoicesWord(count)}',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: palette.ink,
                      fontFeatures: const [FontFeature.tabularFigures()])),
            ],
          ),
          if ((summary?.yesterday) != null) ...[
            const SizedBox(height: 4),
            Text(_againstYesterday(total, summary!.yesterday!),
                style: TextStyle(fontSize: 11, color: palette.muted)),
          ],
        ],
      ),
    );
  }
}

/// The pinned strip under the list: the till, and nothing else competing
/// with it.
/// How today stands against yesterday, in one neutral line. Not green and not
/// red: a day up is not a win and a day down is not a loss, and colour that
/// means something is spent on things that need action.
String _againstYesterday(Money today, Money yesterday) {
  final diff = today.piasters - yesterday.piasters;
  final percent = yesterday.piasters == 0
      ? 0
      : ((diff.abs() * 100) / yesterday.piasters).round();
  if (diff == 0) return 'زي أمس بالظبط';
  final word = diff > 0 ? 'أعلى' : 'أقل';
  return '$word $percent% عن أمس · أمس ${yesterday.grouped}';
}

class _SellBar extends StatelessWidget {
  const _SellBar({required this.onSell});

  final Future<void> Function() onSell;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.line)),
      ),
      child: SizedBox(
        height: Sizes.button,
        width: double.infinity,
        child: FilledButton(
          onPressed: onSell,
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.shopping_cart_rounded, size: 18),
              SizedBox(width: 8),
              Text('بيع جديد'),
            ],
          ),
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
                    // Amber, not red: a shortage and a near expiry are
                    // work to do, not damage. Red is kept for danger.
                    color: alert ? palette.warn : palette.ink,
                    letterSpacing: -0.4)),
            const SizedBox(width: 6),
            Icon(Icons.chevron_left_rounded, size: 18, color: palette.muted),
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
