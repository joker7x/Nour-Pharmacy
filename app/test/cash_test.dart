import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/app.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/sale/sale_controller.dart';

/// 03 الدفع النقدي: the money taken is the money saved, and the change is the
/// difference the customer was handed.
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
        Item(
          id: 2,
          itemCode: '100002',
          name: 'كتافلام 50 مجم',
          parts: 10,
          salesPrice: Money.parse('24.00'),
          costPrice: Money.parse('17.40'),
          stockPacks: 18,
        ),
        Item(
          id: 3,
          itemCode: '100003',
          name: 'فولتارين إيمولجيل',
          parts: 10,
          salesPrice: Money.parse('46.00'),
          costPrice: Money.parse('34.00'),
          stockPacks: 9,
        ),
      ],
    );

Future<ProviderContainer> openSale(WidgetTester tester) async {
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
    child: const PharmacyApp(),
  ));
  await tester.pumpAndSettle();

  await tester.tap(find.text('بيع جديد'));
  await tester.pumpAndSettle();

  final items = await store.allItems();
  final controller = container.read(saleControllerProvider.notifier);
  controller.addItem(items[0], packs: 2);
  controller.addItem(items[1]);
  controller.addItem(items[2]);
  controller.setDiscount(1, 1000);
  await tester.pumpAndSettle();
  return container;
}

String today() {
  final now = DateTime.now();
  return '${now.year}-${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';
}

void main() {
  testWidgets('cash paid with change lands on the ticket', (tester) async {
    final container = await openSale(tester);

    await tester.tap(find.text('الدفع · '));
    await tester.pumpAndSettle();
    expect(find.text('المطلوب نقداً'), findsOneWidget);

    await tester.tap(find.text('100'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('100'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('50'));
    await tester.pumpAndSettle();
    expect(find.text('250.00'), findsWidgets);
    expect(find.text('7.40'), findsWidgets);

    await tester.tap(find.text('تأكيد الدفع · 242.60'));
    await tester.pumpAndSettle();

    final tickets = await container.read(storeProvider).ticketsForDate(today());
    expect(tickets, hasLength(1));
    expect(tickets.first.grandTotal, Money.parse('242.60'));
    expect(tickets.first.paidAmount, Money.parse('250.00'));
    expect(tickets.first.changeAmount, Money.parse('7.40'));
    expect(tickets.first.paymentMethod, 'cash');
  });

  testWidgets('exact cash saves with no change', (tester) async {
    final container = await openSale(tester);

    await tester.tap(find.text('الدفع · '));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('بالضبط'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تأكيد الدفع · 242.60'));
    await tester.pumpAndSettle();

    final tickets = await container.read(storeProvider).ticketsForDate(today());
    expect(tickets, hasLength(1));
    expect(tickets.first.paidAmount, Money.parse('242.60'));
    expect(tickets.first.changeAmount, Money.zero);
  });

  testWidgets('short cash cannot confirm', (tester) async {
    await openSale(tester);
    await tester.tap(find.text('الدفع · '));
    await tester.pumpAndSettle();

    await tester.tap(find.text('100'));
    await tester.pumpAndSettle();

    expect(find.text('المستلم أقل من المطلوب'), findsOneWidget);
    await tester.tap(find.text('المستلم أقل من المطلوب'));
    await tester.pumpAndSettle();
    expect(find.text('المطلوب نقداً'), findsOneWidget);
  });
}
