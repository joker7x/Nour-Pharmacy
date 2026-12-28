import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/app.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/purchase/purchase_archive_screen.dart';
import 'package:pharmacy_app/features/purchase/purchase_controller.dart';
import 'package:pharmacy_app/features/purchase/purchase_screen.dart';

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


/// The invoice page on its own: the router keeps its last page between tests
/// in this file, so the discount tests do not walk the bottom bar.
Future<ProviderContainer> openInvoice(WidgetTester tester,
    {MemoryPharmacyStore? store}) async {
  tester.view.physicalSize = const Size(392 * 2, 850 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [storeProvider.overrideWithValue(store ?? shop())],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: const MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: PurchaseScreen(),
      ),
    ),
  ));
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

    await tester.tap(find.byIcon(Icons.add_rounded).last);
    await tester.pumpAndSettle();
    expect(container.read(purchaseControllerProvider).lines.first.packs, 2);
  });

  testWidgets('a new supplier can be added and is chosen', (tester) async {
    final container = await open(tester);
    final store = container.read(storeProvider) as MemoryPharmacyStore;

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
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
    await tester.tap(find.byIcon(Icons.history_rounded));
    await tester.pumpAndSettle();

    expect(find.text('فاتورة رقم P-218'), findsOneWidget);
    expect(find.text('فاتورة رقم P-104'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'P-104');
    await tester.pumpAndSettle();
    expect(find.text('فاتورة رقم P-104'), findsOneWidget);
    expect(find.text('فاتورة رقم P-218'), findsNothing);

    await tester.enterText(find.byType(TextField), 'النهدي');
    await tester.pumpAndSettle();
    expect(find.text('فاتورة رقم P-104'), findsOneWidget);
    expect(find.text('فاتورة رقم P-218'), findsNothing);

    await tester.enterText(find.byType(TextField), '14/3');
    await tester.pumpAndSettle();
    expect(find.text('فاتورة رقم P-104'), findsOneWidget);
    expect(find.text('فاتورة رقم P-218'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('فاتورة رقم P-218'), findsOneWidget);
  });

  testWidgets('an item search finds every invoice that carried it, any date',
      (tester) async {
    final store = shop();
    await store.insertPurchaseIfAbsent(invoice(
      id: 'p-old',
      code: 'P-104',
      vendor: 'النهدي للتوزيع',
      vendorId: 2,
      date: '2026-03-14',
      total: Money.parse('620.00'),
    ));
    await store.insertPurchaseIfAbsent(PurchaseInvoice(
      id: 'p-other',
      invoiceCode: 'P-219',
      vendorId: 1,
      vendorName: 'ابن سينا للتوزيع',
      invoiceDate: '2026-12-15',
      time: '10:00',
      lines: [
        PurchaseLine.price(
          id: 'p-other-l1',
          item: Item(
            id: 2,
            itemCode: '100002',
            name: 'كتافلام 50 مجم',
            parts: 10,
            salesPrice: Money.parse('24.00'),
            costPrice: Money.parse('17.50'),
          ),
          packs: 4,
        ),
      ],
      subtotal: Money.parse('70.00'),
      taxTotal: Money.zero,
      discountTotal: Money.zero,
      grandTotal: Money.parse('70.00'),
      status: 'received',
    ));

    // The archive screen on its own: the router keeps its last page between
    // tests in this file, so this one does not walk the bottom bar.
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
          child: PurchaseArchiveScreen(),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('فاتورة رقم P-104'), findsOneWidget);
    expect(find.text('فاتورة رقم P-219'), findsOneWidget);

    await tester.tap(find.text('الصنف'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('أوجمنتين 1 جم').last);
    await tester.pumpAndSettle();

    // The March invoice is months back and still found, and the December one
    // that never carried this item drops out.
    expect(find.text('فاتورة رقم P-104'), findsOneWidget);
    expect(find.text('فاتورة رقم P-219'), findsNothing);
    // The item appears once: in the chip that carries it, with its × inside,
    // and not again in a second summary row.
    expect(find.text('أوجمنتين 1 جم'), findsOneWidget);
    expect(find.textContaining('620.00'), findsWidgets);
    expect(tester.takeException(), isNull);
    // The period lives in the filter sheet now, the same sheet the sales
    // archive opens, so the chip row stays one line whatever the labels say.
    expect(find.textContaining('فلتر'), findsWidgets);
    expect(find.text('المدة'), findsNothing);
    expect(find.text('من'), findsNothing);
    expect(find.text('إلى'), findsNothing);
  });

  testWidgets('the filter chips stay on one line on a narrow phone',
      (tester) async {
    final store = shop();
    await store.insertPurchaseIfAbsent(invoice(
      id: 'p-old',
      code: 'P-104',
      vendor: 'النهدي للتوزيع',
      vendorId: 2,
      date: '2026-03-14',
      total: Money.parse('620.00'),
    ));
    tester.view.physicalSize = const Size(320 * 2, 700 * 2);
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
          child: PurchaseArchiveScreen(),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('الصنف'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('أوجمنتين 1 جم').last);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // The period lives in the filter sheet now, the same sheet the sales
    // archive opens, so the chip row stays one line whatever the labels say.
    expect(find.textContaining('فلتر'), findsWidgets);
    expect(find.text('المدة'), findsNothing);
    expect(find.text('من'), findsNothing);
    expect(find.text('إلى'), findsNothing);
  });

  testWidgets('a line discount comes off the line it was typed on',
      (tester) async {
    final container = await openInvoice(tester);
    final items = await container.read(storeProvider).allItems();
    final controller = container.read(purchaseControllerProvider.notifier);
    controller.addItem(items.first);
    controller.update(0, (line) => line.copyWith(packs: 10));
    await tester.pumpAndSettle();

    final ten = container.read(purchaseControllerProvider);
    // The supplier's paper prints سعر الجمهور and a percent off it, so the line
    // is built on the public price: 87.50 a box. The item's stored cost is what
    // he paid last time, and using it as the base charged the percent twice.
    final public = items.first.salesPrice;
    expect(public, Money.parse('87.50'));
    expect(ten.grossTotal, Money(public.piasters * 10));

    // Five pounds off each box is fifty pounds off ten boxes, and the line is
    // the only place it lands.
    // The chip reads «خصم» alone; tapping the word opens the sheet, which now
    // opens on a percent, so this test asks for pounds.
    await tester.tap(find.text('خصم').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('جنيه'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, '0'), '5');
    await tester.pumpAndSettle();
    expect(find.text('50.00'), findsOneWidget);
    await tester.tap(find.text('تم'));
    await tester.pumpAndSettle();

    final state = container.read(purchaseControllerProvider);
    expect(state.discountTotal, Money.parse('50.00'));
    expect(state.total, Money(public.piasters * 10 - 5000));
    expect(state.grossTotal, Money(public.piasters * 10));
  });

  testWidgets('a percent discount off the whole line is exact', (tester) async {
    final container = await openInvoice(tester);
    final items = await container.read(storeProvider).allItems();
    final controller = container.read(purchaseControllerProvider.notifier);
    controller.addItem(items.first);
    controller.update(
        0,
        (line) => line.copyWith(
            packs: 10,
            discount: const LineDiscount(
                cents: 1000, isPercent: true, perBox: false)));
    await tester.pumpAndSettle();

    final state = container.read(purchaseControllerProvider);
    // 10% off 10 boxes at the public price is a tenth of the line, and the
    // total is the rest.
    final gross = items.first.salesPrice.piasters * 10;
    expect(state.discountTotal, Money(gross ~/ 10));
    expect(state.total, Money(gross - gross ~/ 10));
  });
}
