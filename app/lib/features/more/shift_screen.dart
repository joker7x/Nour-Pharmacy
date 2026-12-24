import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/shift_number.dart';
import '../../data/shop_stats.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart' show invoicesWord, todayKey;
import '../../widgets/sub_page.dart';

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
    required this.opening,
    required this.closed,
    required this.nextNumber,
    required this.cashier,
  });

  final DayTotals totals;
  final List<Expense> expenses;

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
  late Future<_ShiftData> _totals;
  final TextEditingController _counted = TextEditingController();
  final TextEditingController _cashier = TextEditingController();

  @override
  void initState() {
    super.initState();
    _totals = _load();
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
                      onSelected: (_) =>
                          setSheetState(() => name.text = quick),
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

  @override
  void dispose() {
    _cashier.dispose();
    _counted.dispose();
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب المعدود في الدرج الأول')),
      );
      return;
    }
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(closed
            ? 'تم تقفيل الوردية رقم $number'
            : 'الوردية دي متقفلة قبل كده'),
      ),
    );
    setState(() {
      _totals = _load();
    });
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
        final opening = data?.opening ?? Money.zero;
        final closed = data?.closed;
        // A closed day shows what it was closed on: its own cashier and its
        // own counted cash, both read-only.
        final lastCashier = (closed != null && closed.cashierName.isNotEmpty)
            ? closed.cashierName
            : (data?.cashier ?? '');
        if (_cashier.text.isEmpty && lastCashier.isNotEmpty) {
          _cashier.text = lastCashier;
        }
        if (closed != null && _counted.text.isEmpty) {
          _counted.text = closed.counted.grouped;
        }
        final drawer = _drawer(expenses);
        final expenseTotal = drawer.outCash;
        // His model: what was in the drawer when the day opened, plus the
        // day's cash sales, minus what went out with a name on it. Once the
        // day is closed the shift itself is the record, so the page reads the
        // figures it was closed on and not a fresh count.
        final openingShown = closed?.opening ?? opening;
        final cashShown = closed?.sales ?? totals.cash;
        final expensesShown = closed?.expenses ?? expenseTotal;
        final expected = closed?.expected ??
            drawer.drawerFrom(opening, totals.cash, totals.returns);
        final counted = closed?.counted ?? Money.tryParse(_counted.text.trim());
        final difference = counted == null ? Money.zero : counted - expected;
        final shift = closed?.number ?? (data?.nextNumber ?? 1);

        return SubPage(
          title: 'وردية رقم $shift · تقفيل اليوم',
          subtitle: 'الورديات والخزينة',
          actionIcon: Icons.payments_outlined,
          body: ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                width: double.infinity,
                color: palette.tonal,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(closed == null ? 'الدرج المتوقع' : 'الدرج المقفول عليه',
                        style:
                            TextStyle(fontSize: 12, color: palette.muted)),
                    const SizedBox(height: 2),
                    Text((closed?.expected ?? expected).grouped,
                        style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: palette.ink,
                            letterSpacing: -0.8)),
                    const SizedBox(height: 4),
                    Text(
                      'افتتاحي ${openingShown.grouped} + مبيعات ${cashShown.grouped}'
                      '${drawer.inCash.piasters == 0 ? '' : ' + داخل ${drawer.inCash.grouped}'}'
                      ' − خارج ${expensesShown.grouped}',
                      style: TextStyle(fontSize: 11, color: palette.muted),
                    ),
                  ],
                ),
              ),
              ListRow(
                title: 'رصيد افتتاحي',
                subtitle: openingShown.isZero
                    ? 'مفيش وردية قبل كده · الدرج فاضي'
                    : 'المعدود في وردية أمس',
                value: openingShown.grouped,
              ),
              ListRow(
                title: 'مبيعات نقدية',
                subtitle:
                    '${totals.ticketCount} ${invoicesWord(totals.ticketCount)} · كلها كاش',
                value: cashShown.grouped,
              ),
              ListRow(
                title: 'مصاريف',
                subtitle: expenses.isEmpty
                    ? 'نقدي من الدرج · اضغط لتسجيل مصروف'
                    : '${expenses.length} مصروف من الدرج',
                value: expensesShown.grouped,
                onTap: closed == null ? _addExpense : null,
              ),
              // Every expense of the day, with its name and its amount, under
              // the shift it came out of.
              for (final expense in expenses)
                ListRow(
                  // What he wrote, or the kind in Arabic. The raw kind used to
                  // print here, so a closing screen read «general · 18:00».
                  title: (expense.note?.trim().isNotEmpty ?? false)
                      ? expense.note!.trim()
                      : expense.label,
                  subtitle: '${expense.time} · من الدرج',
                  value: expense.amount.grouped,
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('اسم الكاشير',
                              style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: palette.ink)),
                          Text('بيتسجل على الوردية',
                              style: TextStyle(
                                  fontSize: 11.5, color: palette.muted)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 160,
                      child: TextField(
                        controller: _cashier,
                        textAlign: TextAlign.end,
                        enabled: closed == null,
                        style: TextStyle(fontSize: 14, color: palette.ink),
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText: 'اسم الكاشير',
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 10, vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('المعدود في الدرج',
                              style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: palette.ink)),
                          Text('عدّ النقد واكتب الرقم',
                              style: TextStyle(
                                  fontSize: 11.5, color: palette.muted)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 130,
                      child: TextField(
                        controller: _counted,
                        textAlign: TextAlign.end,
                        enabled: closed == null,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(_groupCounted),
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: palette.accent),
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText: '0.00',
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 10, vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ListRow(
                title: 'الفرق',
                subtitle: 'المعدود − المتوقع',
                // Before he counts, the difference is unknown, not zero.
                value: counted == null ? '—' : difference.grouped,
              ),
            ],
          ),
          footer: PageAction(
            label: closed == null
                ? 'تقفيل الوردية · ${expected.grouped}'
                : 'الوردية مقفلة · ${closed.counted.grouped}',
            icon: closed == null ? Icons.check : Icons.lock_outline,
            onPressed:
                closed == null
                    ? () => _close(totals, expected, opening, expenseTotal)
                    : null,
          ),
        );
      },
    );
  }
}
