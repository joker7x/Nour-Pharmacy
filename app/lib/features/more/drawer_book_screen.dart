import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/shop_stats.dart' show liveTickets;
import '../../widgets/common.dart' show invoicesWord, todayKey;
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';

/// دفتر الدرج — the drawer as the notebook he already keeps: a line for every
/// movement of the day, the name, what came in, what went out, and the balance
/// running down the page. The two page totals sit at the top corners the way he
/// writes them, and the line he writes lands in the book without leaving the
/// page.
///
/// Nothing here is a new idea: the opening is yesterday's counted cash, the way
/// in is the day's cash sales plus anything he put in, the way out is every
/// named expense, and the balance is what the drawer holds after each line.
class DrawerBookScreen extends ConsumerStatefulWidget {
  const DrawerBookScreen({super.key});

  @override
  ConsumerState<DrawerBookScreen> createState() => _DrawerBookScreenState();
}

/// One line of the book.
class BookLine {
  const BookLine({
    required this.name,
    required this.balance,
    this.cashIn,
    this.cashOut,
    this.strong = false,
  });

  final String name;
  final Money? cashIn;
  final Money? cashOut;

  /// The drawer after this line.
  final Money balance;

  /// The opening and the counted line read heavier than the movements.
  final bool strong;
}

/// The whole page for one day, built from the tickets, the lines he wrote and
/// the shift that closed it.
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
    final totals = DayTotals.of(key, tickets);
    final drawer = DrawerTotals.of(expenses);
    final cashIn = closed?.sales ?? totals.cash;
    final spent = closed?.expenses ?? drawer.outCash;
    final putIn = drawer.inCash;
    final openingShown = closed?.opening ?? opening;

    var balance = openingShown;
    final lines = <BookLine>[
      BookLine(
        name: 'رصيد افتتاحي',
        cashIn: openingShown,
        balance: balance,
        strong: true,
      ),
    ];
    if (cashIn.piasters != 0) {
      balance = balance + cashIn;
      lines.add(BookLine(name: 'مبيعات نقدية', cashIn: cashIn, balance: balance));
    }
    if (totals.returns.piasters != 0) {
      balance = balance - totals.returns;
      lines.add(BookLine(
          name: 'مرتجعات', cashOut: totals.returns, balance: balance));
    }
    // His own lines, in the order he wrote them: in adds, out takes away.
    for (final line in expenses) {
      final isIn = DrawerTotals.isIn(line);
      balance = isIn ? balance + line.amount : balance - line.amount;
      lines.add(BookLine(
        name: _nameOf(line),
        cashIn: isIn ? line.amount : null,
        cashOut: isIn ? null : line.amount,
        balance: balance,
      ));
    }

    final expected = closed?.expected ??
        drawer.drawerFrom(openingShown, cashIn, totals.returns);
    return BookPage(
      lines: lines,
      cashIn: cashIn + putIn,
      cashOut: spent,
      opening: openingShown,
      expected: expected,
      tickets: totals.ticketCount,
      counted: closed?.counted,
      closed: closed != null,
    );
  }

  static String _nameOf(Expense line) {
    final note = line.note?.trim();
    if (note != null && note.isNotEmpty) return note;
    return DrawerTotals.isIn(line) ? 'دخل' : line.label;
  }
}

class _DrawerBookScreenState extends ConsumerState<DrawerBookScreen> {
  late Future<BookPage> _page;
  DateTime _day = DateTime.now();
  bool _saving = false;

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

  /// A line he writes himself: money in the drawer or money out of it, with the
  /// name he would have written beside it.
  Future<void> _addLine() async {
    final amount = TextEditingController();
    final name = TextEditingController();
    var intoDrawer = false;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final typed = Money.tryParse(amount.text.trim());
          final ready = typed != null && typed.piasters > 0;
          return Padding(
            padding: EdgeInsets.fromLTRB(
                18, 16, 18, MediaQuery.of(sheetContext).viewInsets.bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('سطر جديد في الدرج',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: kPalette.ink)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _direction(
                        label: 'خارج',
                        selected: !intoDrawer,
                        onTap: () => setSheetState(() => intoDrawer = false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _direction(
                        label: 'داخل',
                        selected: intoDrawer,
                        onTap: () => setSheetState(() => intoDrawer = true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amount,
                  autofocus: true,
                  textDirection: TextDirection.rtl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setSheetState(() {}),
                  decoration: const InputDecoration(
                      labelText: 'المبلغ', hintText: '0.00'),
                  style: TextStyle(fontSize: 18, color: kPalette.ink),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: name,
                  textDirection: TextDirection.rtl,
                  decoration: const InputDecoration(
                      labelText: 'البيان', hintText: 'توصيل، شاي، دخل …'),
                  style: TextStyle(fontSize: 15, color: kPalette.ink),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: Sizes.button,
                  child: FilledButton(
                    onPressed: ready
                        ? () => Navigator.of(sheetContext).pop(true)
                        : null,
                    child: Text(ready
                        ? '${intoDrawer ? 'داخل' : 'خارج'} ${typed.grouped}'
                        : 'اكتب المبلغ'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (saved != true || !mounted) return;
    final typed = Money.tryParse(amount.text.trim());
    if (typed == null || typed.piasters <= 0) return;
    final store = ref.read(storeProvider);
    final key = todayKey(_day);
    final now = DateTime.now();
    final stamp = '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';
    setState(() => _saving = true);
    // One row, written once, with the direction in its kind so every total can
    // tell it apart without guessing from a sign.
    await store.insertExpenseIfAbsent(Expense(
      id: 'drawer-$key-$stamp-${typed.piasters}-${intoDrawer ? 'in' : 'out'}',
      date: key,
      time: stamp,
      amount: typed,
      kind: intoDrawer ? kDrawerInKind : 'general',
      note: name.text.trim().isEmpty ? null : name.text.trim(),
    ));
    if (!mounted) return;
    setState(() {
      _saving = false;
      _page = _load();
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(intoDrawer
          ? 'اتسجل داخل ${typed.grouped}'
          : 'اتسجل خارج ${typed.grouped}'),
      behavior: SnackBarBehavior.floating,
    ));
  }

  Widget _direction({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? kPalette.accent : kPalette.tonal,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : kPalette.ink)),
        ),
      );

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
          footer: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : _addLine,
                  icon: Icon(Icons.add, size: 20, color: palette.ink),
                  label: Text('سطر جديد: داخل / خارج',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: palette.line),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              PageAction(
                label:
                    'اقفل الوردية على ${(page?.expected ?? Money.zero).grouped}',
                icon: Icons.lock_outline,
                onPressed: () {},
              ),
            ],
          ),
          body: page == null
              ? const SizedBox.shrink()
              : ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _corners(page, palette),
                    _dayBar(palette),
                    _headerRow(palette),
                    for (final line in page.lines) _line(line, palette),
                    if (page.counted != null) ...[
                      _divider(palette),
                      _line(
                        BookLine(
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

  /// Which day he is looking at, and the only two arrows on the page: one pair,
  /// named, away from the way back.
  Widget _dayBar(Palette palette) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
        child: Row(
          children: [
            TextButton(
              onPressed: () => _step(-1),
              child: Text('اليوم اللي فات',
                  style: TextStyle(fontSize: 12, color: palette.muted)),
            ),
            const Spacer(),
            Text(_dayName,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: palette.ink)),
            const Spacer(),
            TextButton(
              onPressed: () => _step(1),
              child: Text('اليوم اللي بعده',
                  style: TextStyle(fontSize: 12, color: palette.muted)),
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
            _cell('الرصيد', 88, palette, bold: true),
            _cell('خارج', 74, palette, bold: true),
            _cell('داخل', 74, palette, bold: true),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: _cell('البيان', null, palette, bold: true),
              ),
            ),
          ],
        ),
      );

  Widget _cell(String text, double? width, Palette palette,
      {bool bold = false}) {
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
      padding: const EdgeInsets.fromLTRB(16, 11, 16, 11),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: palette.line)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 88,
            child: Text(line.balance.grouped,
                textAlign: TextAlign.left,
                maxLines: 1,
                softWrap: false,
                style: money.copyWith(
                    fontSize: 12,
                    color: line.strong ? palette.ink : palette.muted)),
          ),
          SizedBox(
            width: 74,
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
            width: 74,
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
