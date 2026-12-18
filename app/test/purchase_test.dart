import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/app.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/purchase/purchase_controller.dart';

/// المشتريات: a supplier invoice counts whole boxes, a supplier he has never
/// used can be added on the spot, and any saved invoice can be found again by
/// number, supplier or date.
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
          expiryDate: '2027-09-30',
        ),
        Item(
          id: 2,
          itemCode: '100002',
          name: 'كتافلام 50 مجم',
          parts: 10,
          salesPrice: Money.parse('24.00'),
          costPrice: Money.parse('17.50'),
          stockPacks: 18,
          expiryDate: '2027-08-31',
        ),
      ],
      vendors: [
        const Vendor(id: 1, name: 'ابن سينا للتوزيع'),
      ],
    );

Future<ProviderContainer> open(WidgetTester tester,
    {MemoryPharmacyStore? store}) async {
  tester.view.physicalSize = const Size(392 * 2, 850 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  final shopStore = store ?? shop();
  final container = ProviderContainer(
    overrides: [storeProvider.overrideWithValue(shopStore)],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: const PharmacyApp(),
  ));
  await tester.pumpAndSettle();
  await tester.tap(find.text('المشتريات').last);
  await tester.pumpAndSettle();
  return container;
}

PurchaseInvoice invoice({
  required String id,
  required String code,
  required String vendor,
  required int vendorId,
  required String date,
  required Money total,
}) {
  final line = PurchaseLine.price(
    id: '$id-l1',
    item: Item(
      id: 1,
      itemCode: '100001',
      name: 'أوجمنتين 1 جم',
      parts: 10,
      salesPrice: Money.parse('87.50'),
      costPrice: Money.parse('62.00'),
    ),
    packs: 10,
  );
  return PurchaseInvoice(
    id: id,
    invoiceCode: code,
    vendorId: vendorId,
    vendorName: vendor,
    invoiceDate: date,
    time: '11:20',
    lines: [line],
    subtotal: total,
    taxTotal: Money.zero,
    discountTotal: Money.zero,
    grandTotal: total,
    status: 'received',
  );
}

void main() {
  testWidgets('a supplier invoice counts whole boxes only', (tester) async {
    final container = await open(tester);
    final items = await container.read(storeProvider).allItems();
    container.read(purchaseControllerProvider.notifier).addItem(items.first);
    await tester.pumpAndSettle();

    expect(find.text('شريط'), findsNothing);
    expect(find.text('علبة'), findsNothing);
    expect(container.read(purchaseControllerProvider).lines.first.packs, 1);

    await tester.tap(find.byIcon(Icons.add).last);
    await tester.pumpAndSettle();
    expect(container.read(purchaseControllerProvider).lines.first.packs, 2);
  });

  testWidgets('a new supplier can be added and is chosen', (tester) async {
    final container = await open(tester);
    final store = container.read(storeProvider) as MemoryPharmacyStore;

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مورد جديد'));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.widgetWithText(TextField, 'اسم المورد'), 'مكتب النور');
    await tester.enterText(
        find.widgetWithText(TextField, 'التليفون'), '0100 555 1234');
    await tester.tap(find.text('حفظ المورد'));
    await tester.pumpAndSettle();

    final vendors = await store.vendors();
    final created = vendors.where((v) => v.name == 'مكتب النور');
    expect(created, hasLength(1));
    expect(created.first.telephone, '0100 555 1234');
    expect(container.read(purchaseControllerProvider).vendor?.name,
        'مكتب النور');
  });

  testWidgets('an invoice from months back is found by number, supplier, date',
      (tester) async {
    final store = shop();
    await store.insertPurchaseIfAbsent(invoice(
      id: 'p-old',
      code: 'P-104',
      vendor: 'النهدي للتوزيع',
      vendorId: 2,
      date: '2026-03-14',
      total: Money.parse('1613.60'),
    ));
    await store.insertPurchaseIfAbsent(invoice(
      id: 'p-new',
      code: 'P-218',
      vendor: 'ابن سينا للتوزيع',
      vendorId: 1,
      date: '2026-12-15',
      total: Money.parse('1366.00'),
    ));

    await open(tester, store: store);
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();

    expect(find.text('فاتورة #P-218'), findsOneWidget);
    expect(find.text('فاتورة #P-104'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'P-104');
    await tester.pumpAndSettle();
    expect(find.text('فاتورة #P-104'), findsOneWidget);
    expect(find.text('فاتورة #P-218'), findsNothing);

    await tester.enterText(find.byType(TextField), 'النهدي');
    await tester.pumpAndSettle();
    expect(find.text('فاتورة #P-104'), findsOneWidget);
    expect(find.text('فاتورة #P-218'), findsNothing);

    await tester.enterText(find.byType(TextField), '14/3');
    await tester.pumpAndSettle();
    expect(find.text('فاتورة #P-104'), findsOneWidget);
    expect(find.text('فاتورة #P-218'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('فاتورة #P-218'), findsOneWidget);
  });
}
