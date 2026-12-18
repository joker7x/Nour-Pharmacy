import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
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
  const _ShiftData({required this.totals, required this.expenses});
  final DayTotals totals;
  final List<Expense> expenses;
}

class _ShiftScreenState extends ConsumerState<ShiftScreen> {
  late Future<_ShiftData> _totals;
  final TextEditingController _counted = TextEditingController();

  @override
  void initState() {
    super.initState();
    _totals = _load();
  }

  Future<_ShiftData> _load() async {
    final store = ref.read(storeProvider);
    final today = todayKey(DateTime.now());
    final tickets = await store.ticketsForDate(today);
    final expenses = await store.expensesBetween(today, today);
    return _ShiftData(totals: DayTotals.of(today, tickets), expenses: expenses);
  }

  Money _expenseTotal(List<Expense> expenses) => expenses.fold(
      Money.zero, (Money sum, Expense expense) => sum + expense.amount);

  /// Cash out of the drawer. The shift report subtracts it, so the drawer can
  /// never be read off the tickets alone.
  Future<void> _addExpense() async {
    final amount = TextEditingController();
    final note = TextEditingController();
    var kind = 'general';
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
              Wrap(
                spacing: 8,
                children: [
                  for (final entry in const [
                    ('general', 'مصاريف'),
                    ('bills', 'فواتير'),
                    ('transport', 'مواصلات'),
                    ('cleaning', 'نظافة'),
                    ('maintenance', 'صيانة'),
                  ])
                    ChoiceChip(
                      label: Text(entry.$2),
                      selected: kind == entry.$1,
                      onSelected: (_) => setSheetState(() => kind = entry.$1),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'المبلغ'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: note,
                decoration: const InputDecoration(labelText: 'ملاحظة'),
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
                    await store.insertExpenseIfAbsent(Expense(
                      id: 'exp-${now.microsecondsSinceEpoch}',
                      date: todayKey(now),
                      time:
                          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
                      amount: money,
                      kind: kind,
                      note: note.text.trim().isEmpty ? null : note.text.trim(),
                    ));
                    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                    if (mounted) setState(() => _totals = _load());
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
    note.dispose();
  }

  @override
  void dispose() {
    _counted.dispose();
    super.dispose();
  }

  /// Closes the shift: writes what the drawer should have held, what was
  /// counted, and the difference, once. A retry cannot close it twice.
  Future<void> _close(DayTotals totals, Money expected) async {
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
    final previous = await store.closedShifts(limit: 1);
    final number = previous.isEmpty ? 1 : previous.first.number + 1;
    final now = DateTime.now();
    final closed = await store.insertShiftIfAbsent(Shift(
      id: 'shift-${now.microsecondsSinceEpoch}',
      number: number,
      date: todayKey(now),
      openedAt: totals.ticketCount == 0 ? '' : todayKey(now),
      closedAt:
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      cashierName: '',
      sales: totals.gross,
      returns: totals.returns,
      expenses: Money.zero,
      expected: expected,
      counted: counted,
    ));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(closed
            ? 'تم تقفيل الوردية #$number'
            : 'الوردية دي متقفلة قبل كده'),
      ),
    );
    setState(() => _totals = _load());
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
        final expenseTotal = _expenseTotal(expenses);
        final expected = totals.net - expenseTotal;
        final counted = Money.tryParse(_counted.text.trim());
        final difference = counted == null ? Money.zero : counted - expected;
        final shift = totals.ticketCount == 0 ? 1 : 1;

        return SubPage(
          title: 'وردية #$shift · تقفيل اليوم',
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
                    Text('الدرج المتوقع',
                        style:
                            TextStyle(fontSize: 12, color: palette.muted)),
                    const SizedBox(height: 2),
                    Text(expected.grouped,
                        style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: palette.ink,
                            letterSpacing: -0.8)),
                    const SizedBox(height: 4),
                    Text(
                      'مبيعات نقدية ${totals.net.grouped} − مصاريف ${expenseTotal.grouped}',
                      style: TextStyle(fontSize: 11, color: palette.muted),
                    ),
                  ],
                ),
              ),
              ListRow(
                title: 'مبيعات نقدية',
                subtitle: '${totals.ticketCount} ${invoicesWord(totals.ticketCount)} · كلها كاش',
                value: totals.gross.grouped,
              ),
              ListRow(
                title: 'مرتجعات',
                subtitle: 'خصمت قبل الصافي',
                value: totals.returns.grouped,
              ),
              ListRow(
                title: 'مصاريف',
                subtitle: expenses.isEmpty
                    ? 'نقدي من الدرج · اضغط لتسجيل مصروف'
                    : '${expenses.length} مصروف من الدرج',
                value: expenseTotal.grouped,
                onTap: _addExpense,
              ),
              ListRow(
                title: 'مشتريات كاش',
                subtitle: 'بتتحسب من فاتورة المورد',
                value: '0.00',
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
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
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
                value: difference.grouped,
              ),
            ],
          ),
          footer: PageAction(
            label: 'تقفيل الوردية · ${expected.grouped}',
            icon: Icons.check,
            onPressed: () => _close(totals, expected),
          ),
        );
      },
    );
  }
}
