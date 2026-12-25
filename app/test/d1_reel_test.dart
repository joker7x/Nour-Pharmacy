import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/invoices/invoices_screen.dart';
import 'package:pharmacy_app/widgets/common.dart' show todayKey;

/// D1: the archive is a reel. One ticket at a time, the position says where he
/// is in the whole archive, and he comes back to the ticket he stopped on.
Item item(int id) => Item(
      id: id,
      itemCode: '1000$id',
      name: 'صنف $id',
      parts: 10,
      salesPrice: Money.parse('46.00'),
      costPrice: Money.parse('30.00'),
      stockPacks: 10,
    );

PosTicket ticket(String n, String total) => PosTicket(
      id: 't$n',
      ticketNumber: n,
      type: 'cash',
      date: todayKey(DateTime.now()),
      time: '18:55',
      createdAt: todayKey(DateTime.now()),
      shiftId: 1,
      cashierName: 'محمد',
      lines: [
        SaleLine.price(id: 'l$n', item: item(1), packs: 1),
        SaleLine.price(id: 'l$n-2', item: item(2), packs: 2),
      ],
      subtotal: Money.parse(total),
      discount: Money.zero,
      grandTotal: Money.parse(total),
      paidAmount: Money.parse(total),
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
    );

Future<MemoryPharmacyStore> shop() async {
  final store = MemoryPharmacyStore(items: [item(1), item(2)]);
  for (final n in ['49249', '49250', '49251']) {
    await store.insertTicketIfAbsent(ticket(n, '97.50'));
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
        child: InvoicesScreen(),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the reel shows one ticket and where he is in the archive',
      (tester) async {
    final store = await shop();
    await open(tester, store);

    expect(find.text('فاتورة 49251'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.text('97.50'), findsWidgets);
    expect(find.text('طباعة'), findsOneWidget);
    expect(find.text('مشاركة'), findsOneWidget);
    expect(find.text('صورة'), findsOneWidget);
  });

  testWidgets('swiping down moves to the next ticket and the position follows',
      (tester) async {
    final store = await shop();
    await open(tester, store);

    await tester.drag(find.byType(PageView), const Offset(0, -600));
    await tester.pumpAndSettle();

    expect(find.text('فاتورة 49250'), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget);
  });

  testWidgets('the ticket he stopped on is the ticket he comes back to',
      (tester) async {
    final store = await shop();
    await open(tester, store);
    await tester.drag(find.byType(PageView), const Offset(0, -600));
    await tester.pumpAndSettle();

    final here =
        tester.widgetList<Text>(find.textContaining(' / 3')).first.data;
    expect(here, isNotNull);

    // Leave the archive and come back: the screen is built again from scratch.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await open(tester, store);

    expect(find.text(here!), findsOneWidget);
  });
}
