import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/data/seed.dart';
import 'package:pharmacy_app/data/shop_stats.dart';
import 'package:pharmacy_app/features/more/customers_screen.dart';

/// العملاء: a record, not a ledger. The person saved by hand and the person
/// the counter only knows from a ticket are the same line, and the count in
/// the header is the number of lines under it.
MemoryPharmacyStore shop() => MemoryPharmacyStore(
      items: [
        Item(
          id: 1,
          itemCode: '100001',
          name: 'أوجمنتين 1 جم',
          parts: 10,
          salesPrice: Money.parse('87.50'),
          costPrice: Money.parse('62.00'),
          stockPacks: 24,
        ),
      ],
    );

String day(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

PosTicket ticket({
  required String id,
  required Item item,
  required DateTime date,
  int packs = 1,
  String? name,
  String? phone,
}) {
  final line = SaleLine.price(id: '$id-a', item: item, packs: packs);
  return PosTicket(
    id: id,
    ticketNumber: id,
    type: 'cash',
    date: day(date),
    time: '12:00',
    createdAt: day(date),
    shiftId: 1,
    cashierName: 'محمد',
    lines: [line],
    subtotal: line.lineTotal,
    discount: Money.zero,
    grandTotal: line.lineTotal,
    paidAmount: line.lineTotal,
    changeAmount: Money.zero,
    paymentMethod: 'cash',
    status: 'completed',
    customerName: name,
    customerPhone: phone,
  );
}

void main() {
  test('a saved customer and their tickets are one row', () async {
    final store = shop();
    final item = (await store.allItems()).first;
    final now = DateTime.now();

    await store.insertTicketIfAbsent(ticket(
      id: 't1',
      item: item,
      date: now,
      packs: 2,
      name: 'أحمد سعيد',
      phone: '0100 123 4567',
    ));
    await store.insertTicketIfAbsent(ticket(
      id: 't2',
      item: item,
      date: now.subtract(const Duration(days: 30)),
      name: 'أحمد سعيد',
      phone: '0100 123 4567',
    ));
    await store.insertTicketIfAbsent(ticket(
      id: 't3',
      item: item,
      date: now,
      packs: 1,
      name: 'سارة حسن',
      phone: '0106 339 8120',
    ));
    // Saved with the same phone, typed without the spaces.
    await store.upsertCustomer(const Customer(
      id: 1,
      name: 'أحمد سعيد',
      phone: '01001234567',
      note: 'بياخد الدوا الشهري',
    ));
    // Saved and has never bought yet.
    await store.upsertCustomer(const Customer(
      id: 2,
      name: 'نهى سمير',
      phone: '0109 552 6671',
    ));

    final stats = await ShopStats.load(store, now: now);
    final rows = stats.customerRows();

    expect(rows, hasLength(3), reason: 'two ticket people plus one new one');
    expect(stats.customers, rows.length, reason: 'header must tie to the list');

    final ahmed = rows.firstWhere((row) => row.name == 'أحمد سعيد');
    expect(ahmed.id, 1, reason: 'the saved record owns the row');
    expect(ahmed.visits, 2);
    expect(ahmed.note, 'بياخد الدوا الشهري');
    expect(ahmed.total, Money.parse('262.50'));
    expect(ahmed.last, isNotNull);
    expect(ahmed.last!.day, now.day);

    final sara = rows.firstWhere((row) => row.name == 'سارة حسن');
    expect(sara.id, isNull, reason: 'known from a ticket, not saved yet');
    expect(sara.visits, 1);

    final noha = rows.firstWhere((row) => row.name == 'نهى سمير');
    expect(noha.id, 2);
    expect(noha.visits, 0);
    expect(noha.total, Money.zero);
  });

  test('the demo shelf keeps his five customers', () async {
    final store = MemoryPharmacyStore();
    await seedIfEmpty(store);
    final stats = await ShopStats.load(store);
    expect(stats.customerRows(), hasLength(5));
    expect(stats.customers, 5);
    expect(stats.savedCustomers, hasLength(2));
  });

  testWidgets('a new customer saved from the form shows in the list',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final store = shop();
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: CustomersScreen(),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('مفيش عملاء مسجلين لسه'), findsOneWidget);

    await tester.tap(find.text('عميل جديد').first);
    await tester.pumpAndSettle();
    expect(find.text('عميل جديد'), findsWidgets);

    // The save button must be on screen at his phone's size, not under the
    // fold: the sheet's fields scroll above a pinned action.
    final save = tester.getRect(find.text('حفظ'));
    expect(save.bottom, lessThanOrEqualTo(850),
        reason: 'حفظ must not sit below the fold at 392x850');

    await tester.enterText(find.byType(TextField).at(0), 'هالة منير');
    await tester.enterText(find.byType(TextField).at(1), '0100 999 8877');
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    final saved = await store.customers();
    expect(saved, hasLength(1));
    expect(saved.first.name, 'هالة منير');
    expect(saved.first.phone, '0100 999 8877');
    expect(saved.first.createdAt, isNotEmpty);
    expect(find.text('هالة منير'), findsOneWidget);
  });

  testWidgets('the sheet keeps حفظ on screen when space is tight',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 620 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final store = shop();
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: CustomersScreen(),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('عميل جديد').first);
    await tester.pumpAndSettle();

    final save = tester.getRect(find.text('حفظ'));
    expect(save.bottom, lessThanOrEqualTo(620),
        reason: 'the pinned action stays on screen at 620 tall');
  });
}
