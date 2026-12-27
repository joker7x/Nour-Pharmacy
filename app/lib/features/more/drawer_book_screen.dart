import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/shop_stats.dart' show liveTickets;
import '../../widgets/common.dart' show invoicesWord;
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';

/// دفتر الدرج — the drawer as the notebook he already keeps, one page per
/// shift: a line for every movement, the name, what came in, what went out, and
/// the balance running down the page. The two page totals sit at the top
/// corners the way he writes them, and the line he writes lands in the book
/// without leaving the page.
///
/// The shift is the unit: الصباحي من 8 لـ4، والمسائي من 4 لـ11. The evening
/// keeps the hours after 11 too, until the morning opens, because the morning
/// opens on the cash the evening counted.
class DrawerBookScreen extends ConsumerStatefulWidget {
  const DrawerBookScreen({super.key, this.shift});

  /// The shift to open on. Null means the shift that is open right now.
  final ShiftWindow? shift;

  @override
  ConsumerState<DrawerBookScreen> createState() => _DrawerBookScreenState();
}

/// One line of the book.
class BookLine {
  const BookLine({
    required this.name,
    required this.balance,
    this.time = '',
    this.cashIn,
    this.cashOut,
    this.strong = false,
  });

  final String name;

  /// The hour he wrote it, `2:15 م`. Empty on the totals lines, which are the
  /// shift itself rather than a moment in it.
  final String time;
  final Money? cashIn;
  final Money? cashOut;

  /// The drawer after this line.
  final Money balance;
  final bool strong;
}

/// One shift's page, built from its tickets, the lines he wrote and the close
/// that ended it.
class BookPage {
  const BookPage({
    required this.lines,
    required this.cashIn,
    required this.cashOut,
    required this.opening,
    required this.expected,
    required this.tickets,
    this.openingNote = '',
    this.counted,
    this.closed = false,
  });

  final List<BookLine> lines;
  final Money cashIn;
  final Money cashOut;
  final Money opening;
  final Money expected;

  /// Why the opening is what it is, when it was not a count.
  final String openingNote;
  final int tickets;
  final Money? counted;
  final bool closed;

  Money? get difference => counted == null ? null : counted! - expected;

  static BookPage of({
    required List<PosTicket> tickets,
    required List<Expense> lines,
    required ShiftOpening opening,
    Shift? closed,
  }) {
    final totals = DayTotals.of('', tickets);
    final drawer = DrawerTotals.of(lines);
    final cashIn = closed?.sales ?? totals.cash;
    final spent = closed?.expenses ?? drawer.outCash;

    var balance = closed?.opening ?? opening.amount;
    final book = <BookLine>[
      BookLine(
        name: 'رصيد افتتاحي',
        balance: balance,
        strong: true,
      ),
    ];
    if (cashIn.piasters != 0) {
      balance = balance + cashIn;
      book.add(BookLine(name: 'مبيعات نقدية', cashIn: cashIn, balance: balance));
    }
    if (totals.returns.piasters != 0) {
      balance = balance - totals.returns;
      book.add(BookLine(
          name: 'مرتجعات', cashOut: totals.returns, balance: balance));
    }
    for (final line in lines) {
      final isIn = DrawerTotals.isIn(line);
      balance = isIn ? balance + line.amount : balance - line.amount;
      book.add(BookLine(
        name: _nameOf(line),
        time: _clock(line.time),
        cashIn: isIn ? line.amount : null,
        cashOut: isIn ? null : line.amount,
        balance: balance,
      ));
    }

    final expected = closed?.expected ??
        drawer.drawerFrom(
            closed?.opening ?? opening.amount, cashIn, totals.returns);
    return BookPage(
      lines: book,
      cashIn: cashIn + drawer.inCash,
      cashOut: spent,
      opening: closed?.opening ?? opening.amount,
      expected: expected,
      openingNote: closed == null ? opening.note : '',
      tickets: totals.ticketCount,
      counted: closed?.counted,
      closed: closed != null,
    );
  }

  /// `14:15` as he reads it: `2:15 م`.
  static String _clock(String? time) {
    final parts = (time ?? '').split(':');
    if (parts.length < 2) return '';
    final hour = int.tryParse(parts[0]);
    final minute = parts[1];
    if (hour == null) return '';
    final suffix = hour < 12 ? 'ص' : 'م';
    final shown = hour % 12 == 0 ? 12 : hour % 12;
    return '$shown:$minute $suffix';
  }

  static String _nameOf(Expense line) {
    final note = line.note?.trim();
    if (note != null && note.isNotEmpty) return note;
    return DrawerTotals.isIn(line) ? 'دخل' : line.label;
  }
}

class _DrawerBookScreenState extends ConsumerState<DrawerBookScreen> {
  late Future<BookPage> _page;
  late ShiftWindow _shift;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _shift = widget.shift ?? ShiftWindow.at(DateTime.now());
    _page = _load();
  }

  Future<BookPage> _load() async {
    final store = ref.read(storeProvider);
    final from = _shift.date;
    final to = _shift.end.day == _shift.start.day
        ? _shift.date
        : _keyOf(_shift.end);
    final tickets = liveTickets(await store.ticketsBetween(from, to));
    final lines = await store.expensesBetween(from, to);
    final shifts = await store.closedShifts(limit: 60);

    final closed = _closedFor(shifts, _shift);
    final previousWindow = _shift.previous;
    final previousClosed = _closedFor(shifts, previousWindow);

    ShiftOpening opening;
    if (previousClosed != null) {
      opening = ShiftOpening.of(
          previousCounted: previousClosed.counted, previousExpected: null);
    } else {
      // The shift before was never closed: what its own numbers say the drawer
      // held is the opening, and the page says it was not counted.
      final pFrom = previousWindow.date;
      final pTo = previousWindow.end.day == previousWindow.start.day
          ? previousWindow.date
          : _keyOf(previousWindow.end);
      final pTickets = previousWindow
          .ticketsIn(liveTickets(await store.ticketsBetween(pFrom, pTo)));
      final pLines =
          previousWindow.linesIn(await store.expensesBetween(pFrom, pTo));
      final before = _closedFor(shifts, previousWindow.previous);
      final pOpening = before?.counted ?? Money.zero;
      final pTotals = DayTotals.of('', pTickets);
      final pDrawer = DrawerTotals.of(pLines);
      final expected = pDrawer.drawerFrom(pOpening, pTotals.cash, pTotals.returns);
      opening = ShiftOpening.of(
          previousCounted: null,
          previousExpected:
              pTickets.isEmpty && pLines.isEmpty && before == null
                  ? null
                  : expected);
    }

    return BookPage.of(
      tickets: _shift.ticketsIn(tickets),
      lines: _shift.linesIn(lines),
      opening: opening,
      closed: closed,
    );
  }

  /// A closed shift of this window. A close written before shifts existed
  /// carries the plain day id, and it is that day's evening close.
  static Shift? _closedFor(List<Shift> shifts, ShiftWindow window) {
    for (final shift in shifts) {
      if (shift.id == window.storeId) return shift;
      if (window.kind == ShiftKind.evening && shift.id == 'shift-${window.date}') {
        return shift;
      }
    }
    return null;
  }

  static String _keyOf(DateTime at) =>
      '${at.year.toString().padLeft(4, '0')}-'
      '${at.month.toString().padLeft(2, '0')}-'
      '${at.day.toString().padLeft(2, '0')}';

  void _step(int direction) {
    setState(() {
      _shift = direction < 0 ? _shift.previous : _shift.next;
      _page = _load();
    });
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
                  decoration:
                      const InputDecoration(labelText: 'المبلغ', hintText: '0.00'),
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
                    onPressed:
                        ready ? () => Navigator.of(sheetContext).pop(true) : null,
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
    final now = DateTime.now();
    final stamp = '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';
    setState(() => _saving = true);
    await store.insertExpenseIfAbsent(Expense(
      id: 'drawer-${_shift.date}-$stamp-${typed.piasters}-'
          '${intoDrawer ? 'in' : 'out'}',
      // The line belongs to the page he is writing it on, not to whatever
      // today happens to be: a shift page opened later must still land its
      // own day, or the day's drawer total will not tie.
      date: _shift.date,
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

  /// Closing asks first, in words, with the figure in the question. Nothing is
  /// written until he has seen the number and said yes.
  Future<void> _close(BookPage page) async {
    final counted = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final typed = Money.tryParse(counted.text.trim());
          return AlertDialog(
            backgroundColor: kPalette.surface,
            title: Text('هتقفل ${_shift.name} على ${page.expected.grouped}؟',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: kPalette.ink)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'الدرج المتوقع ${page.expected.grouped}. عدّ اللي في الدرج '
                  'واكتبه، والتقفيل بيتسجل مرة واحدة.',
                  style: TextStyle(fontSize: 13, color: kPalette.muted),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: counted,
                  autofocus: true,
                  textDirection: TextDirection.rtl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setDialogState(() {}),
                  decoration: const InputDecoration(
                      labelText: 'المعدود في الدرج', hintText: '0.00'),
                  style: TextStyle(fontSize: 16, color: kPalette.ink),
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
                onPressed: typed == null
                    ? null
                    : () => Navigator.of(dialogContext).pop(true),
                child: Text(
                    typed == null ? 'اكتب المعدود' : 'اقفل على ${typed.grouped}',
                    style: TextStyle(
                        fontSize: 14,
                        color: typed == null ? kPalette.muted : kPalette.accent)),
              ),
            ],
          );
        },
      ),
    );
    final typed = Money.tryParse(counted.text.trim());
    if (confirmed != true || typed == null || !mounted) return;
    final store = ref.read(storeProvider);
    final shifts = await store.closedShifts(limit: 60);
    final previous = _closedFor(shifts, _shift.previous);
    final number = shifts.isEmpty
        ? 1
        : shifts.map((s) => s.number).reduce((a, b) => a > b ? a : b) + 1;
    final now = DateTime.now();
    setState(() => _saving = true);
    final wrote = await store.insertShiftIfAbsent(Shift(
      id: _shift.storeId,
      number: number,
      date: _shift.date,
      openedAt: _shift.startStamp,
      closedAt: '${_keyOf(now)} ${now.hour.toString().padLeft(2, '0')}:'
          '${now.minute.toString().padLeft(2, '0')}',
      cashierName: previous?.cashierName ?? '',
      sales: page.cashIn,
      returns: Money.zero,
      expenses: page.cashOut,
      opening: page.opening,
      expected: page.expected,
      counted: typed,
    ));
    if (!mounted) return;
    setState(() {
      _saving = false;
      _page = _load();
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(wrote
          ? 'اتقفل ${_shift.name} على ${typed.grouped}'
          : '${_shift.name} متقفل قبل كده'),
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
          title: _shift.title,
          subtitle: 'دفتر الدرج · ${_shift.dayLabel}',
          back: '/more',
          footer: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : _addLine,
                  icon: Icon(Icons.add_rounded, size: 20, color: palette.ink),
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
                label: page == null || page.closed
                    ? '${_shift.name} مقفول'
                    : 'اقفل ${_shift.name} على ${page.expected.grouped}',
                icon: Icons.lock_rounded,
                onPressed: page == null || page.closed || _saving
                    ? null
                    : () => _close(page),
              ),
            ],
          ),
          body: page == null
              ? const SizedBox.shrink()
              : ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _corners(page, palette),
                    _shiftBar(palette),
                    if (page.openingNote.isNotEmpty) _note(page, palette),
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
            // His sentence, in his order: دخل، خرج، والرصيد.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
            Column(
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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('الدرج ${page.closed ? 'المقفول' : 'المتوقع'}',
                      style: TextStyle(fontSize: 11, color: palette.muted)),
                  const SizedBox(height: 2),
                  Text((page.counted ?? page.expected).grouped,
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: palette.ink,
                          letterSpacing: -0.6,
                          fontFeatures: const [FontFeature.tabularFigures()])),
                ],
              ),
            ),
          ],
        ),
      );

  /// Where the opening came from, when it was not a count.
  Widget _note(BookPage page, Palette palette) => Container(
        width: double.infinity,
        color: palette.surface,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Text(page.openingNote,
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 11.5, color: palette.muted)),
      );

  /// Which shift he is looking at, and the only two arrows on the page: one
  /// pair, named, away from the way back.
  Widget _shiftBar(Palette palette) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
        child: Row(
          children: [
            _neighbour(palette, label: 'السابق', back: true),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: palette.accent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_shift.name} · '
                '${_shift.kind == ShiftKind.morning ? '8 — 4' : '4 — 11'}',
                style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white),
              ),
            ),
            const Spacer(),
            _neighbour(palette, label: 'التالي', back: false),
          ],
        ),
      );

  Widget _neighbour(Palette palette,
          {required String label, required bool back}) =>
      TextButton(
        onPressed: () => _step(back ? -1 : 1),
        style: TextButton.styleFrom(
          foregroundColor: palette.muted,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: palette.line),
          ),
        ),
        child: Text(label,
            style: TextStyle(fontSize: 12.5, color: palette.muted)),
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
          textAlign: TextAlign.right,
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
                textAlign: TextAlign.right,
                maxLines: 1,
                softWrap: false,
                style: money.copyWith(
                    fontSize: 12,
                    color: line.strong ? palette.ink : palette.muted)),
          ),
          SizedBox(
            width: 74,
            child: Text(line.cashOut?.grouped ?? '—',
                textAlign: TextAlign.right,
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
                textAlign: TextAlign.right,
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(line.name,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              line.strong ? FontWeight.w700 : FontWeight.w500,
                          color: palette.ink)),
                  if (line.time.isNotEmpty)
                    Text(line.time,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                            fontSize: 10.5,
                            color: palette.muted,
                            fontFeatures: const [FontFeature.tabularFigures()])),
                ],
              ),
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
