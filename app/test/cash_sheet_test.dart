import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/app.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/sale/sale_controller.dart';

/// A1: الدفع is a sheet over the invoice. The invoice stays on screen behind
/// it, the money taken is the money saved, and the change is what the
/// customer was handed.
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

Future<void> openSheet(WidgetTester tester) async {
  await tester.tap(find.text('الدفع · '));
  await tester.pumpAndSettle();
}

String today() {
  final now = DateTime.now();
  return '${now.year}-${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';
}

void main() {
  testWidgets('the sheet opens over the invoice with the amount due',
      (tester) async {
    await openSale(tester);
    await openSheet(tester);

    expect(find.text('الدفع النقدي'), findsOneWidget);
    expect(find.text('المطلوب'), findsWidgets);
    expect(find.text('خصم على الفاتورة'), findsWidgets);
    expect(find.text('242.60'), findsWidgets);
  });

  testWidgets('cash paid with change lands on the ticket', (tester) async {
    final container = await openSale(tester);
    await openSheet(tester);

    await tester.tap(find.text('100'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('100'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('50'));
    await tester.pumpAndSettle();
    expect(find.text('250.00'), findsWidgets);
    expect(find.text('7.40'), findsWidgets);

    await tester.tap(find.text('تم البيع · 242.60'));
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
    await openSheet(tester);

    await tester.tap(find.text('بالضبط'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تم البيع · 242.60'));
    await tester.pumpAndSettle();

    final tickets = await container.read(storeProvider).ticketsForDate(today());
    expect(tickets, hasLength(1));
    expect(tickets.first.paidAmount, Money.parse('242.60'));
    expect(tickets.first.changeAmount, Money.zero);
  });

  testWidgets('short cash says ناقص and cannot confirm', (tester) async {
    await openSale(tester);
    await openSheet(tester);

    await tester.tap(find.text('100'));
    await tester.pumpAndSettle();

    expect(find.text('ناقص'), findsOneWidget);
    expect(find.text('142.60'), findsWidgets);
    final button = tester.widget<FilledButton>(find.byType(FilledButton).last);
    expect(button.onPressed, isNull);
  });

  testWidgets('مسح clears what was typed', (tester) async {
    await openSale(tester);
    await openSheet(tester);

    await tester.tap(find.text('100'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مسح'));
    await tester.pumpAndSettle();

    expect(find.text('250.00'), findsNothing);
    expect(find.text('ناقص'), findsOneWidget);
  });
}
