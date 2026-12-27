import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/revision.dart';
import '../../data/shift_number.dart';
import '../../data/shop_stats.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart' show arabicDate, todayKey;
import '../../widgets/notice.dart';
import '../../widgets/sub_page.dart';
import '../../widgets/states.dart';

/// الورديات والخزينة — page 16. What the drawer should hold, what was counted,
/// and the difference between them. Closing the shift is the one write that
/// waits until the app is in his hand.
class ShiftScreen extends ConsumerStatefulWidget {
  const ShiftScreen({super.key});

  @override
  ConsumerState<ShiftScreen> createState() => _ShiftScreenState();
}

class _ShiftData {
  const _ShiftData({
    required this.totals,
    required this.expenses,
    required this.tickets,
    required this.opening,
    required this.closed,
    required this.nextNumber,
    required this.cashier,
  });

  final DayTotals totals;
  final List<Expense> expenses;

  /// Every ticket of the day, so the statement can show each movement and not
  /// only its total.
  final List<PosTicket> tickets;

  /// What the drawer held when the day opened: the counted cash of the shift
  /// before it.
  final Money opening;

  /// The shift of this day, once it is closed. A day closes once.
  final Shift? closed;

  /// The number the shift of today takes when it closes.
  final int nextNumber;

  /// The cashier of the last shift, offered again so he does not retype it
  /// every day.
  final String cashier;
}

class _ShiftScreenState extends ConsumerState<ShiftScreen> {
  /// A refusal that stays under the header.
  String? _notice;

  late Future<_ShiftData> _totals;
  final TextEditingController _counted = TextEditingController();

  /// What the screen has to say about the count, said above the buttons.
  String? _hint;
  final TextEditingController _cashier = TextEditingController();

  @override
  void initState() {
    super.initState();
    _totals = _load();
    _restoreCounted();
    // A sale made at the counter moves the drawer while this screen sits
    // behind it. The load is a day of tickets and one expenses row.
    ref.listenManual(booksRevisionProvider, (_, __) {
      if (!mounted) return;
      setState(() {
        _totals = _load();
      });
    });
  }

  /// The counted cash he typed, kept on the phone as he types it.
  ///
  /// It used to live in the text field and nowhere else: leave the screen, or
  /// have the app killed at the counter, and the number he had just counted
  /// through was gone and had to be counted again. One key per day, so
  /// yesterday's count never appears in today's drawer.
  String get _countedKey => 'shift.counted.${todayKey(DateTime.now())}';

  Future<void> _restoreCounted() async {
    try {
      final values = await ref.read(storeProvider).appSettings();
      final saved = (values[_countedKey] ?? '').trim();
      if (!mounted || saved.isEmpty) return;
      // What he typed wins over an empty field, and never overwrites a number
      // he has already started typing on this visit.
      if (_counted.text.trim().isNotEmpty) return;
      setState(() {
        _counted.text = saved;
        _counted.selection =
            TextSelection.collapsed(offset: _counted.text.length);
      });
    } catch (_) {
      // A screen that cannot read its own note still counts.
    }
  }

  Future<void> _rememberCounted() async {
    try {
      await ref.read(storeProvider).setAppSetting(_countedKey, _counted.text);
    } catch (_) {
      // Nothing to say: the number is still on the screen.
    }
  }

  Future<_ShiftData> _load() async {
    final store = ref.read(storeProvider);
    final today = todayKey(DateTime.now());
    final tickets = liveTickets(await store.ticketsForDate(today));
    final expenses = await store.expensesBetween(today, today);
    final shifts = await store.closedShifts(limit: 5);
    Shift? closed;
    Shift? previous;
    for (final shift in shifts) {
      if (shift.date == today) {
        closed ??= shift;
      } else {
        previous ??= shift;
      }
    }
    return _ShiftData(
      totals: DayTotals.of(today, tickets),
      expenses: expenses,
      tickets: tickets,
      // Yesterday's closing cash is today's opening cash, the way he keeps the
      // drawer: the money never leaves, it only moves.
      opening: previous?.counted ?? Money.zero,
      closed: closed,
      nextNumber: previous == null ? 1 : previous.number + 1,
      cashier: previous?.cashierName ?? '',
    );
  }

  /// Cash out of the drawer, and cash he put in, kept apart: the page shows
  /// both lines and the drawer is the opening plus what came in minus what
  /// went out.
  DrawerTotals _drawer(List<Expense> expenses) => DrawerTotals.of(expenses);

  /// Cash out of the drawer. The shift report subtracts it, so the drawer can
  /// never be read off the tickets alone.
  Future<void> _addExpense() async {
    final amount = TextEditingController();
    final name = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
              18, 16, 18, MediaQuery.of(sheetContext).viewInsets.bottom + 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('مصروف من الدرج',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: kPalette.ink)),
              const SizedBox(height: 12),
              TextField(
                controller: name,
                onChanged: (_) => setSheetState(() {}),
                decoration: const InputDecoration(
                    labelText: 'اسم المصروف', hintText: 'طلبية، إيجار، …'),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final quick in const ['طلبية', 'إيجار', 'بضاعة'])
                    ChoiceChip(
                      label: Text(quick),
                      selected: name.text == quick,
                      onSelected: (_) => setSheetState(() => name.text = quick),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'المبلغ'),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 50,
                child: FilledButton(
                  onPressed: () async {
                    final money = Money.tryParse(amount.text.trim());
                    if (money == null || money.isZero) return;
                    final now = DateTime.now();
                    final store = ref.read(storeProvider);
                    final label = name.text.trim();
                    await store.insertExpenseIfAbsent(Expense(
                      id: 'exp-${now.microsecondsSinceEpoch}',
                      date: todayKey(now),
                      time:
                          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
                      amount: money,
                      kind: label.isEmpty ? 'مصاريف' : label,
                    ));
                    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                    if (mounted) {
                      setState(() {
                        _totals = _load();
                      });
                    }
                  },
                  child: const Text('حفظ المصروف'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    amount.dispose();
    name.dispose();
  }

  /// The result of closing a shift, said in the page. A red card would be
  /// wrong here: the shift closed fine.
  final NoticeController _line = NoticeController();

  @override
  void dispose() {
    _cashier.dispose();
    _counted.dispose();
    _line.dispose();
    super.dispose();
  }

  /// Closes the shift: writes what the drawer should have held, what was
  /// The counted cash is money on this screen, so it is written the way every
  /// other figure here is written: 4,057.99, not 4057.99.
  void _groupCounted() {
    final raw = _counted.text.replaceAll(',', '').trim();
    if (raw.isEmpty || raw.endsWith('.')) return;
    if (!RegExp(r'^\d+(\.\d{0,2})?$').hasMatch(raw)) return;
    final value = Money.tryParse(raw);
    if (value == null) return;
    final grouped = value.grouped;
    if (grouped == _counted.text) return;
    _counted.value = TextEditingValue(
      text: grouped,
      selection: TextSelection.collapsed(offset: grouped.length),
    );
  }

  /// counted, and the difference, once. A retry cannot close it twice.
  Future<void> _close(
      DayTotals totals, Money expected, Money opening, Money expenses) async {
    final counted = Money.tryParse(_counted.text.trim());
    if (counted == null) {
      // Said above the buttons, never on top of them: a toast that covers
      // «اقفل الوردية» hides the very thing he pressed.
      setState(() => _hint = 'اكتب المعدود في الدرج الأول');
      return;
    }
    if (_hint != null) setState(() => _hint = null);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kPalette.surface,
        title: Text('تقفيل الوردية',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: kPalette.ink)),
        content: Text(
          'المتوقع ${expected.grouped} والمعدود ${counted.grouped}. '
          'التقفيل بيتسجل مرة واحدة.',
          style: TextStyle(fontSize: 13.5, color: kPalette.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('رجوع',
                style: TextStyle(fontSize: 14, color: kPalette.ink)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('اقفل الوردية',
                style: TextStyle(fontSize: 14, color: kPalette.accent)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final store = ref.read(storeProvider);
    final number = await shiftNumberFor(store);
    final now = DateTime.now();
    final today = todayKey(now);
    // One shift per day: the id carries the date, so a second attempt on the
    // same day finds the shift already there and writes nothing.
    final closed = await store.insertShiftIfAbsent(Shift(
      id: 'shift-$today',
      number: number,
      date: today,
      openedAt: today,
      closedAt:
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      cashierName: _cashier.text.trim(),
      sales: totals.cash,
      returns: totals.returns,
      expenses: expenses,
      opening: opening,
      expected: expected,
      counted: counted,
    ));
    if (!mounted) return;
    if (!closed) {
      // A refusal stays on the screen: nothing was closed, and he needs to
      // know that after the sheet has gone.
      setState(() => _notice = 'الوردية دي متقفلة قبل كده — مفيش حاجة اتغيرت');
    } else {
      _line.say('تم تقفيل الوردية رقم $number');
    }
    // Closing a shift moves the number on home and المزيد, and changes what
    // the drawer's numbers are, so both counters move.
    if (closed) {
      ref.read(headerRevisionProvider).bump();
      ref.read(booksRevisionProvider).bump();
    }
    setState(() {
      _totals = _load();
    });
  }

  /// Every movement of the drawer, oldest first: a sale puts money in, a
  /// return and an expense take it out. The order is the clock, which is how
  /// he reads the drawer back.
  List<_Move> _moves(List<PosTicket> tickets, List<Expense> expenses) {
    final moves = <_Move>[];
    for (final ticket in tickets) {
      if (ticket.type == 'return') {
        moves.add(_Move(
          time: ticket.time,
          label: 'مرتجع فاتورة ${ticket.ticketNumber}',
          delta: Money(-ticket.grandTotal.piasters.abs()),
          out: true,
        ));
        continue;
      }
      moves.add(_Move(
        time: ticket.time,
        label: 'فاتورة بيع ${ticket.ticketNumber}',
        delta: ticket.grandTotal,
        out: false,
      ));
    }
    for (final expense in expenses) {
      final name = _expenseName(expense);
      if (DrawerTotals.isIn(expense)) {
        moves.add(_Move(
          time: expense.time,
          label: '$name · داخل الدرج',
          delta: expense.amount,
          out: false,
        ));
      } else {
        moves.add(_Move(
          time: expense.time,
          label: '$name · مصروف',
          delta: Money(-expense.amount.piasters),
          out: true,
        ));
      }
    }
    moves.sort((a, b) => a.time.compareTo(b.time));
    return moves;
  }

  /// What he called the expense. He types the name himself («كهربا», «طلبية»),
  /// so the typed name is the name; the fixed codes only stand in for the ones
  /// that come from elsewhere.
  String _expenseName(Expense expense) {
    final note = expense.note?.trim();
    if (note != null && note.isNotEmpty) return note;
    const coded = {'bills', 'transport', 'cleaning', 'maintenance', 'salary'};
    return coded.contains(expense.kind) ? expense.label : expense.kind;
  }

  /// A negative amount reads −1,200.00, with the minus he uses, never -1200.
  String _signed(Money money) => money.piasters < 0
      ? '−${Money(-money.piasters).grouped}'
      : '+${money.grouped}';

  String _balanceText(Money money) =>
      money.piasters < 0 ? '−${Money(-money.piasters).grouped}' : money.grouped;

  /// The day in three parts, the way he talks about it.
  String _partOf(String time) {
    final hour = int.tryParse(time.split(':').first) ?? 0;
    if (hour < 12) return 'الصبح';
    if (hour < 18) return 'بعد الضهر';
    return 'بالليل';
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return FutureBuilder<_ShiftData>(
      future: _totals,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final totals =
            data?.totals ?? DayTotals.of(todayKey(DateTime.now()), const []);
        final expenses = data?.expenses ?? const <Expense>[];
        final tickets = data?.tickets ?? const <PosTicket>[];
        final closed = data?.closed;
        // A closed day shows what it was closed on: its own cashier and its
        // own counted cash, both read-only.
        final lastCashier = (closed != null && closed.cashierName.isNotEmpty)
            ? closed.cashierName
            : (data?.cashier ?? '');
        if (_cashier.text.isEmpty && lastCashier.isNotEmpty) {
          _cashier.text = lastCashier;
        }

        final drawer = _drawer(expenses);
        final openingShown = closed?.opening ?? data?.opening ?? Money.zero;
        final expected = closed?.expected ??
            drawer.drawerFrom(openingShown, totals.cash, totals.returns);
        final counted = closed?.counted ?? Money.tryParse(_counted.text.trim());
        final difference = counted == null ? Money.zero : counted - expected;
        final shift = closed?.number ?? (data?.nextNumber ?? 1);
        final moves = _moves(tickets, expenses);

        // The statement: every movement in the order it happened, the drawer's
        // balance beside each one, and the drawer itself at the foot of the
        // column. Nothing here is a form.
        final rows = <Widget>[];
        var running = openingShown;
        String? part;
        for (final move in moves) {
          final here = _partOf(move.time);
          if (here != part) {
            part = here;
            rows.add(_partHeading(here));
          }
          running = running + move.delta;
          rows.add(_moveRow(move, running));
        }

        return SubPage(
          title: 'كشف الخزنة',
          notice: NoticeLine(controller: _line),
          subtitle:
              '${arabicDate(DateTime.now()).split(' ').skip(1).join(' ')} · وردية $shift',
          actionIcon: Icons.payments_rounded,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            children: [
              if (_notice != null)
                ErrorCard(
                  message: _notice!,
                  onRetry: () => setState(() => _notice = null),
                ),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(Radii.card),
                  border: Border.all(color: palette.line),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('بداية الوردية',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: palette.ink)),
                        ),
                        const SizedBox(width: 8),
                        Text(openingShown.grouped,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: palette.ink)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Divider(height: 1, color: palette.line),
                    if (rows.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: EmptyState(
                          icon: Icons.payments_rounded,
                          title: 'مفيش حركة على الدرج النهاردة',
                          reason: 'أول بيع أو مصروف هيتسجل هنا',
                        ),
                      )
                    else
                      ...rows,
                    const SizedBox(height: 6),
                    Divider(height: 1, color: palette.line),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text('المفروض في الدرج',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: palette.ink)),
                        ),
                        const SizedBox(width: 8),
                        Text(expected.grouped,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: palette.ink)),
                      ],
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
            ],
          ),
          footer: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            decoration: BoxDecoration(
              color: palette.surface,
              border: Border(top: BorderSide(color: palette.line)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Text('العدّ الفعلي',
                        style: TextStyle(fontSize: 12.5, color: palette.muted)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: closed != null
                            ? Align(
                                alignment: Alignment.centerRight,
                                child: Text(closed.counted.grouped,
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: palette.ink)),
                              )
                            : TextField(
                                controller: _counted,
                                textAlign: TextAlign.end,
                                enabled: closed == null,
                                keyboardType: TextInputType.number,
                                onChanged: (_) {
                                  setState(() {
                                    _hint = null;
                                    _groupCounted();
                                  });
                                  // Written as he types, so the count survives
                                  // leaving the screen.
                                  unawaited(_rememberCounted());
                                },
                                style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: palette.ink),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  hintText: '0.00',
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 10),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Nothing beside the field until there is a number to
                    // compare: an empty dash there reads as a minus button
                    // that does nothing when he presses it.
                    if (counted != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: difference.isZero ? palette.tint : palette.hot,
                          borderRadius: BorderRadius.circular(Radii.field),
                        ),
                        child: Text(_balanceText(difference),
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: difference.isZero
                                    ? palette.accent
                                    : palette.onHot)),
                      ),
                  ],
                ),
                if (_hint != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: palette.warm,
                      borderRadius: BorderRadius.circular(Radii.field),
                    ),
                    child: Text(_hint!,
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: palette.onWarm)),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          onPressed: closed == null ? _addExpense : null,
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: palette.line),
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(Radii.button)),
                          ),
                          child: Text('مصروف +',
                              style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: palette.ink)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 48,
                        child: FilledButton(
                          onPressed: closed == null
                              ? () => _close(totals, expected, openingShown,
                                  drawer.outCash)
                              : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.accent,
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(Radii.button)),
                          ),
                          child: Text(
                              closed == null
                                  ? 'اقفل الوردية'
                                  : 'الوردية مقفلة · ${closed.counted.grouped}',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: palette.onAccent)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _partHeading(String label) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 10, 0, 2),
        child: Align(
          alignment: Alignment.centerRight,
          child: Text(label,
              style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: kPalette.muted,
                  letterSpacing: 0.2)),
        ),
      );

  Widget _moveRow(_Move move, Money balance) {
    final palette = kPalette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Text(move.time,
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 11, color: palette.muted)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(move.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: palette.ink)),
          ),
          const SizedBox(width: 8),
          Text(_signed(move.delta),
              textDirection: TextDirection.ltr,
              style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: palette.ink)),
          const SizedBox(width: 10),
          SizedBox(
            width: 74,
            child: Text(_balanceText(balance),
                textAlign: TextAlign.left,
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 11, color: palette.muted)),
          ),
        ],
      ),
    );
  }
}

class _Move {
  const _Move({
    required this.time,
    required this.label,
    required this.delta,
    required this.out,
  });

  final String time;
  final String label;

  /// Signed: what the drawer gained or lost with this movement.
  final Money delta;
  final bool out;
}
