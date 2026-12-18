import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/more/reports_screen.dart';
import 'package:pharmacy_app/widgets/common.dart' show todayKey;

/// التقارير: the same figures over the period he picks — a day, a week, two
/// weeks or a month.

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

PosTicket ticket(String id, int daysBack, String total) {
  final when = DateTime.now().subtract(Duration(days: daysBack));
  final date = todayKey(when);
  final item = shelfItem;
  return PosTicket(
    id: id,
    ticketNumber: id,
    type: 'cash',
    date: date,
    time: '10:00',
    createdAt: date,
    shiftId: 1,
    cashierName: 'محمد',
    lines: [
      SaleLine(
        id: '$id-l1',
        itemId: item.id,
        name: item.name,
        itemCode: item.itemCode,
        parts: item.parts,
        packs: 1,
        units: 0,
        salesPrice: Money.parse(total),
        unitPrice: Money.parse(total),
        discountBasisPoints: 0,
        subtotal: Money.parse(total),
        discount: Money.zero,
        lineTotal: Money.parse(total),
        expiryDate: item.expiryDate,
        costPrice: item.costPrice,
      ),
    ],
    subtotal: Money.parse(total),
    discount: Money.zero,
    grandTotal: Money.parse(total),
    paidAmount: Money.parse(total),
    changeAmount: Money.zero,
    paymentMethod: 'cash',
    status: 'completed',
  );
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
      locale: Locale('ar', 'EG'),
      supportedLocales: [Locale('ar', 'EG'), Locale('en')],
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: ReportsScreen(),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('each period counts only its own days', (tester) async {
    final store = MemoryPharmacyStore(items: [shelfItem]);
    await store.insertTicketIfAbsent(ticket('t-today', 0, '87.50'));
    await store.insertTicketIfAbsent(ticket('t-3', 3, '50.00'));
    await store.insertTicketIfAbsent(ticket('t-10', 10, '40.00'));
    await store.insertTicketIfAbsent(ticket('t-40', 40, '30.00'));

    await open(tester, store);

    // Today is the one ticket from today.
    expect(find.text('87.50'), findsWidgets);
    expect(find.text('137.50'), findsNothing);

    // Two weeks takes today, the ticket three days back and the one ten days
    // back, and leaves the forty-day-old ticket out.
    await tester.tap(find.text('أسبوعين'));
    await tester.pumpAndSettle();
    expect(find.text('177.50'), findsWidgets);

    // A month still does not reach forty days back.
    await tester.tap(find.text('الشهر'));
    await tester.pumpAndSettle();
    expect(find.text('177.50'), findsWidgets);
    expect(find.text('207.50'), findsNothing);
  });

  testWidgets('the expenses he types into the shift reach the report',
      (tester) async {
    final store = MemoryPharmacyStore(items: [shelfItem]);
    await store.insertTicketIfAbsent(ticket('t-today', 0, '573.50'));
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

    // مصاريف is the sum of the day's shift expenses, and the drawer is the
    // sales minus them: the two screens cannot disagree about the same day.
    expect(find.text('3,300.00'), findsWidgets);
    expect(find.text('-2,726.50'), findsWidgets);
  });

  testWidgets('the drawer chains the opening balance the shift carried in',
      (tester) async {
    final store = MemoryPharmacyStore(items: [shelfItem]);
    final today = todayKey(DateTime.now());
    await store.insertShiftIfAbsent(Shift(
      id: 'shift-prev',
      number: 3,
      date: todayKey(DateTime.now().subtract(const Duration(days: 1))),
      openedAt: '',
      closedAt: '22:00',
      cashierName: 'د/محمد وجيه',
      sales: Money.parse('400.00'),
      returns: Money.zero,
      expenses: Money.zero,
      expected: Money.parse('10000.00'),
      counted: Money.parse('10000.00'),
    ));
    await store.insertTicketIfAbsent(ticket('t-today', 0, '573.50'));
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

    // 10,000 + 573.50 − 3,300 = 7,273.50, the same drawer the shift screen
    // closes on.
    expect(find.text('10,000.00'), findsWidgets);
    expect(find.text('7,273.50'), findsWidgets);
  });

  testWidgets('the من and إلى chips open a date picker', (tester) async {
    await open(tester, MemoryPharmacyStore(items: [shelfItem]));

    await tester.tap(find.text('من'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.byType(TextButton).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('إلى'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });
}
