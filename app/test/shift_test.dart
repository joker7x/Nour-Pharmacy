import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/more/shift_screen.dart';
import 'package:pharmacy_app/widgets/common.dart' show todayKey;

/// الورديات والخزينة: opening carried from the shift before, plus the day's
/// cash sales, minus the day's named expenses, against what he counted. One
/// shift per day, closed once.

Item get shelfItem => Item(
      id: 1,
      itemCode: '100001',
      name: 'أوجمنتين 1 جم',
      parts: 10,
      salesPrice: Money.parse('87.50'),
      costPrice: Money.parse('62.00'),
      stockPacks: 20,
      expiryDate: '2027-09-30',
    );

Future<MemoryPharmacyStore> shop({
  String? withSale,
  Money yesterdayClosing = Money.zero,
}) async {
  final store = MemoryPharmacyStore(items: [shelfItem]);
  final now = DateTime.now();
  final today = todayKey(now);
  if (withSale != null) {
    await store.insertTicketIfAbsent(PosTicket(
      id: 't1',
      ticketNumber: '1',
      type: 'cash',
      date: today,
      time: '10:00',
      createdAt: today,
      shiftId: 1,
      cashierName: 'محمد',
      lines: [
        SaleLine.price(id: 't1-l1', item: shelfItem, packs: 1),
      ],
      subtotal: Money.parse(withSale),
      discount: Money.zero,
      grandTotal: Money.parse(withSale),
      paidAmount: Money.parse(withSale),
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
    ));
  }
  if (!yesterdayClosing.isZero) {
    final yesterday = todayKey(now.subtract(const Duration(days: 1)));
    await store.insertShiftIfAbsent(Shift(
      id: 'shift-$yesterday',
      number: 1,
      date: yesterday,
      openedAt: yesterday,
      closedAt: '22:00',
      cashierName: '',
      sales: Money.parse('100.00'),
      returns: Money.zero,
      expenses: Money.zero,
      expected: yesterdayClosing,
      counted: yesterdayClosing,
      opening: Money.zero,
    ));
  }
  return store;
}

Future<void> open(WidgetTester tester, MemoryPharmacyStore store) async {
  tester.view.physicalSize = const Size(392 * 2, 850 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [storeProvider.overrideWithValue(store)],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: const MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: ShiftScreen(),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('yesterday closing plus today cash minus expenses is the drawer',
      (tester) async {
    final store = await shop(
      withSale: '573.50',
      yesterdayClosing: Money.parse('10000.00'),
    );
    final today = todayKey(DateTime.now());
    await store.insertExpenseIfAbsent(Expense(
      id: 'e1',
      date: today,
      time: '12:00',
      amount: Money.parse('1500.00'),
      kind: 'طلبية',
    ));
    await store.insertExpenseIfAbsent(Expense(
      id: 'e2',
      date: today,
      time: '13:00',
      amount: Money.parse('1800.00'),
      kind: 'إيجار',
    ));

    await open(tester, store);

    // 10,000 + 573.50 − 3,300 = 7,273.50
    expect(find.text('7,273.50'), findsWidgets);
    expect(find.text('10,000.00'), findsWidgets);
    // Both expenses are statement lines, with their names, in the order the
    // money left, and the balance beside each one.
    expect(find.textContaining('طلبية'), findsWidgets);
    expect(find.textContaining('إيجار'), findsWidgets);
    expect(find.text('الصبح'), findsOneWidget);
    expect(find.text('بعد الضهر'), findsOneWidget);
    expect(find.text('+573.50'), findsOneWidget);
    expect(find.text('−1,500.00'), findsOneWidget);
    expect(find.text('−1,800.00'), findsOneWidget);
    expect(find.text('10,573.50'), findsOneWidget);
    expect(find.text('9,073.50'), findsOneWidget);
  });

  testWidgets('a day closes once', (tester) async {
    final store = await shop(withSale: '573.50');
    await open(tester, store);

    await tester.enterText(find.byType(TextField).last, '573.50');
    await tester.pumpAndSettle();
    await tester.tap(find.text('اقفل الوردية'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'اقفل الوردية'));
    await tester.pumpAndSettle();

    final today = todayKey(DateTime.now());
    final shifts = await store.closedShifts();
    expect(shifts.where((shift) => shift.date == today), hasLength(1));
    final closed = shifts.firstWhere((shift) => shift.date == today);
    expect(closed.expected, Money.parse('573.50'));
    expect(closed.counted, Money.parse('573.50'));
    expect(closed.opening, Money.zero);

    // The page now says it is closed and offers no second closing.
    // The page reloads its day after the write; give that read its pump.
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.textContaining('الوردية مقفلة'), findsOneWidget);
  });
}
