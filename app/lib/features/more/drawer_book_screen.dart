import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../data/shop_stats.dart' show liveTickets;
import '../../widgets/common.dart' show invoicesWord, todayKey;
import '../../widgets/sub_page.dart';

/// دفتر الدرج — the drawer as the notebook he already keeps: a line for every
/// movement of the day, the date on the right, the name beside it, what came in,
/// what went out, and the balance running down the page. The two page totals sit
/// at the top corners the way he writes them.
///
/// Nothing here is a new idea: the opening is yesterday's counted cash, the way
/// in is the day's cash sales, the way out is every named expense, and the
/// balance is what the drawer holds after each line.
class DrawerBookScreen extends ConsumerStatefulWidget {
  const DrawerBookScreen({super.key});

  @override
  ConsumerState<DrawerBookScreen> createState() => _DrawerBookScreenState();
}

/// One line of the book.
class BookLine {
  const BookLine({
    required this.date,
    required this.name,
    required this.balance,
    this.cashIn,
    this.cashOut,
    this.strong = false,
  });

  /// dd/mm, written the way he writes it.
  final String date;
  final String name;
  final Money? cashIn;
  final Money? cashOut;

  /// The drawer after this line.
  final Money balance;

  /// The opening and the counted line read heavier than the movements.
  final bool strong;
}

/// The whole page for one day, built from the tickets, the expenses and the
/// shift that closed it.
class BookPage {
  const BookPage({
    required this.lines,
    required this.cashIn,
    required this.cashOut,
    required this.opening,
    required this.expected,
    required this.tickets,
    this.counted,
    this.closed = false,
  });

  final List<BookLine> lines;
  final Money cashIn;
  final Money cashOut;
  final Money opening;
  final Money expected;

  /// How many tickets the day's cash came from.
  final int tickets;
  final Money? counted;
  final bool closed;

  Money? get difference => counted == null ? null : counted! - expected;

  static BookPage of({
    required DateTime day,
    required List<PosTicket> tickets,
    required List<Expense> expenses,
    required Money opening,
    Shift? closed,
  }) {
    final key = todayKey(day);
    final short = '${day.day.toString().padLeft(2, '0')}/'
        '${day.month.toString().padLeft(2, '0')}';
    final totals = DayTotals.of(key, tickets);
    final cashIn = closed?.sales ?? totals.cash;
    final spent = closed?.expenses ??
        expenses.fold<Money>(Money.zero, (sum, e) => sum + e.amount);
    final openingShown = closed?.opening ?? opening;

    var balance = openingShown;
    final lines = <BookLine>[
      BookLine(
        date: short,
        name: 'رصيد افتتاحي',
        cashIn: openingShown,
        balance: balance,
        strong: true,
      ),
    ];
    if (cashIn.piasters != 0) {
      balance = balance + cashIn;
      lines.add(BookLine(
        date: short,
        name: 'مبيعات نقدية',
        cashIn: cashIn,
        balance: balance,
      ));
    }
    if (totals.returns.piasters != 0) {
      balance = balance - totals.returns;
      lines.add(BookLine(
        date: short,
        name: 'مرتجعات',
        cashOut: totals.returns,
        balance: balance,
      ));
    }
    if (closed == null) {
      for (final expense in expenses) {
        balance = balance - expense.amount;
        lines.add(BookLine(
          date: short,
          name: expense.note?.trim().isNotEmpty == true
              ? expense.note!.trim()
              : expense.label,
          cashOut: expense.amount,
          balance: balance,
        ));
      }
    } else {
      // A closed day keeps its own numbers: the expenses are already inside
      // the total it was closed on, so they are not added up again here.
      for (final expense in expenses) {
        lines.add(BookLine(
          date: short,
          name: expense.note?.trim().isNotEmpty == true
              ? expense.note!.trim()
              : expense.label,
          cashOut: expense.amount,
          balance: balance,
        ));
      }
      balance = closed.expected;
    }

    final expected = closed?.expected ?? openingShown + cashIn - totals.returns - spent;
    return BookPage(
      lines: lines,
      cashIn: cashIn,
      cashOut: closed?.expenses ?? spent,
      opening: openingShown,
      expected: expected,
      tickets: totals.ticketCount,
      counted: closed?.counted,
      closed: closed != null,
    );
  }
}

class _DrawerBookScreenState extends ConsumerState<DrawerBookScreen> {
  late Future<BookPage> _page;
  DateTime _day = DateTime.now();

  @override
  void initState() {
    super.initState();
    _page = _load();
  }

  Future<BookPage> _load() async {
    final store = ref.read(storeProvider);
    final key = todayKey(_day);
    final tickets = liveTickets(await store.ticketsForDate(key));
    final expenses = await store.expensesBetween(key, key);
    final shifts = await store.closedShifts(limit: 40);
    Shift? closed;
    Shift? previous;
    for (final shift in shifts) {
      if (shift.date == key) {
        closed ??= shift;
      } else if (previous == null && shift.date.compareTo(key) < 0) {
        previous = shift;
      }
    }
    return BookPage.of(
      day: _day,
      tickets: tickets,
      expenses: expenses,
      opening: previous?.counted ?? Money.zero,
      closed: closed,
    );
  }

  void _step(int days) {
    setState(() {
      _day = _day.add(Duration(days: days));
      _page = _load();
    });
  }

  String get _dayName {
    final now = DateTime.now();
    final same = _day.year == now.year &&
        _day.month == now.month &&
        _day.day == now.day;
    return same
        ? 'النهاردة'
        : '${_day.day.toString().padLeft(2, '0')}/'
            '${_day.month.toString().padLeft(2, '0')}/${_day.year}';
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return FutureBuilder<BookPage>(
      future: _page,
      builder: (context, snapshot) {
        final page = snapshot.data;
        return SubPage(
          title: 'دفتر الدرج · $_dayName',
          subtitle: 'الورديات والخزينة',
          back: '/more',
          extraActions: [
            IconButton(
              onPressed: () => _step(-1),
              icon: Icon(Icons.chevron_right, color: palette.ink),
              tooltip: 'اليوم اللي فات',
            ),
            IconButton(
              onPressed: () => _step(1),
              icon: Icon(Icons.chevron_left, color: palette.ink),
              tooltip: 'اليوم اللي بعده',
            ),
          ],
          footer: PageAction(
            label: 'اقفل الوردية على ${(page?.expected ?? Money.zero).grouped}',
            icon: Icons.lock_outline,
            onPressed: () {},
          ),
          body: page == null
              ? const SizedBox.shrink()
              : ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _corners(page, palette),
                    _headerRow(palette),
                    for (final line in page.lines) _line(line, palette),
                    if (page.counted != null) ...[
                      _divider(palette),
                      _line(
                        BookLine(
                          date: _dayName == 'النهاردة'
                              ? '${_day.day.toString().padLeft(2, '0')}/'
                                  '${_day.month.toString().padLeft(2, '0')}'
                              : '',
                          name: 'المعدود في الدرج',
                          balance: page.counted!,
                          strong: true,
                        ),
                        palette,
                      ),
                      _difference(page, palette),
                    ],
                    const SizedBox(height: 10),
                  ],
                ),
        );
      },
    );
  }

  /// The two totals he writes at the top corners of the page.
  Widget _corners(BookPage page, Palette palette) => Container(
        color: palette.tonal,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('خارج',
                      style: TextStyle(fontSize: 11, color: palette.muted)),
                  const SizedBox(height: 2),
                  Text(page.cashOut.grouped,
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: palette.ink,
                          fontFeatures: const [FontFeature.tabularFigures()])),
                ],
              ),
            ),
            Column(
              children: [
                Text('الدرج ${page.closed ? 'المقفول' : 'المتوقع'}',
                    style: TextStyle(fontSize: 11, color: palette.muted)),
                const SizedBox(height: 2),
                Text(page.expected.grouped,
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: palette.ink,
                        letterSpacing: -0.6,
                        fontFeatures: const [FontFeature.tabularFigures()])),
              ],
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('داخل · ${page.tickets} ${invoicesWord(page.tickets)}',
                      style: TextStyle(fontSize: 11, color: palette.muted)),
                  const SizedBox(height: 2),
                  Text(page.cashIn.grouped,
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: palette.ink,
                          fontFeatures: const [FontFeature.tabularFigures()])),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _headerRow(Palette palette) => Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: palette.line)),
        ),
        child: Row(
          children: [
            _cell('الرصيد', 78, palette, bold: true),
            _cell('خارج', 68, palette, bold: true),
            _cell('داخل', 68, palette, bold: true),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: _cell('البيان', null, palette, bold: true),
              ),
            ),
            _cell('التاريخ', 40, palette, bold: true),
          ],
        ),
      );

  Widget _cell(String text, double? width, Palette palette, {bool bold = false}) {
    final style = TextStyle(
      fontSize: 10.5,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      color: palette.muted,
    );
    if (width == null) {
      return Text(text,
          textAlign: TextAlign.right,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style);
    }
    return SizedBox(
      width: width,
      child: Text(text,
          textAlign: TextAlign.left,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style),
    );
  }

  Widget _line(BookLine line, Palette palette) {
    final money = TextStyle(
      fontSize: 12.5,
      fontWeight: line.strong ? FontWeight.w700 : FontWeight.w500,
      color: palette.ink,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 9, 16, 9),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: palette.line)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 78,
            child: Text(line.balance.grouped,
                textAlign: TextAlign.left,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                style: money.copyWith(
                    fontSize: 12,
                    color: line.strong ? palette.ink : palette.muted)),
          ),
          SizedBox(
            width: 68,
            child: Text(line.cashOut?.grouped ?? '—',
                textAlign: TextAlign.left,
                maxLines: 1,
                softWrap: false,
                style: money.copyWith(
                    fontSize: 12,
                    color: line.cashOut == null ? palette.muted : palette.danger,
                    fontWeight: FontWeight.w500)),
          ),
          SizedBox(
            width: 68,
            child: Text(line.cashIn?.grouped ?? '—',
                textAlign: TextAlign.left,
                maxLines: 1,
                softWrap: false,
                style: money.copyWith(
                    fontSize: 12,
                    color: line.cashIn == null ? palette.muted : palette.ink,
                    fontWeight: FontWeight.w500)),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Text(line.name,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight:
                          line.strong ? FontWeight.w700 : FontWeight.w500,
                      color: palette.ink)),
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(line.date,
                textAlign: TextAlign.left,
                maxLines: 1,
                style: TextStyle(
                    fontSize: 10.5,
                    color: palette.muted,
                    fontFeatures: const [FontFeature.tabularFigures()])),
          ),
        ],
      ),
    );
  }

  Widget _divider(Palette palette) => Container(height: 2, color: palette.ink);

  Widget _difference(BookPage page, Palette palette) {
    final difference = page.difference ?? Money.zero;
    final over = difference.piasters > 0;
    final under = difference.piasters < 0;
    final text = difference.piasters == 0
        ? 'الدرج مظبوط زي ما هو'
        : over
            ? 'زيادة ${difference.grouped} في الدرج'
            : 'عجز ${difference.abs().grouped} في الدرج';
    return Container(
      width: double.infinity,
      color: palette.tonal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Text(text,
          textAlign: TextAlign.right,
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: over || under ? palette.danger : palette.ink)),
    );
  }
}
