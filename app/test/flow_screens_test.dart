import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/app.dart';
import 'package:pharmacy_app/data/providers.dart';

/// Walks the app the way the pharmacist does — المخازن, then a row, then the
/// + — and photographs what comes up at 392 wide with the real icon font.
const double kWidth = 392;
const double kHeight = 850;

MemoryPharmacyStore shopStore() => MemoryPharmacyStore(
      items: [
        Item(
          id: 1,
          itemCode: '100001',
          name: 'أوجمنتين 1 جم',
          category: 'مضاد حيوي',
          shelfLocation: 'A-12',
          parts: 10,
          salesPrice: Money.parse('87.50'),
          costPrice: Money.parse('62.00'),
          stockPacks: 24,
          minStockAlert: 10,
          expiryDate: '2027-09-30',
        ),
        Item(
          id: 2,
          itemCode: '100002',
          name: 'كتافلام 50 مجم',
          parts: 10,
          salesPrice: Money.parse('24.00'),
          costPrice: Money.parse('17.40'),
          stockPacks: 18,
          minStockAlert: 20,
          expiryDate: '2027-03-31',
        ),
        Item(
          id: 3,
          itemCode: '100003',
          name: 'فولتارين إيمولجيل',
          parts: 10,
          salesPrice: Money.parse('46.00'),
          costPrice: Money.parse('34.00'),
          stockPacks: 9,
          minStockAlert: 10,
          expiryDate: '2027-02-28',
        ),
      ],
      vendors: [
        const Vendor(
          id: 1,
          name: 'ابن سينا للتوزيع',
          minimumOrder: Money(150000),
        ),
      ],
    );

Future<void> loadFonts() async {
  final plex = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    plex.addFont(Future.value(ByteData.view(File(file).readAsBytesSync().buffer)));
  }
  await plex.load();

  final icons = FontLoader('MaterialIcons');
  icons.addFont(Future.value(ByteData.view(File(
          '/downloads/toolchain/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
      .readAsBytesSync()
      .buffer)));
  await icons.load();
}

Future<void> seedLedger(ProviderContainer container) async {
  final store = container.read(storeProvider) as MemoryPharmacyStore;
  await store.recordStockMovements([
    const StockMovement(
      id: 'm1',
      itemId: 1,
      refType: 'open',
      refId: 'open',
      packsDelta: 20,
      unitsDelta: 0,
      at: '2026-12-01T09:00:00',
      reason: 'رصيد افتتاحي',
    ),
    const StockMovement(
      id: 'm2',
      itemId: 1,
      refType: 'purchase',
      refId: 'p1',
      packsDelta: 10,
      unitsDelta: 0,
      at: '2026-12-17T11:20:00',
      reason: 'فاتورة مورد 87774',
    ),
    const StockMovement(
      id: 'm3',
      itemId: 1,
      refType: 'sale',
      refId: 's1',
      packsDelta: -4,
      unitsDelta: 0,
      at: '2026-12-17T13:12:00',
      reason: 'فاتورة بيع 4821',
    ),
    const StockMovement(
      id: 'm4',
      itemId: 1,
      refType: 'sale',
      refId: 's2',
      packsDelta: -2,
      unitsDelta: 0,
      at: '2026-12-17T14:01:00',
      reason: 'فاتورة بيع 4824',
    ),
  ]);
}

Future<ProviderContainer> open(
    WidgetTester tester, Future<void> Function(ProviderContainer)? prepare) async {
  tester.view.physicalSize = const Size(kWidth * 2, kHeight * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [storeProvider.overrideWithValue(shopStore())],
  );
  addTearDown(container.dispose);
  if (prepare != null) await prepare(container);

  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: const PharmacyApp(),
  ));
  await tester.pumpAndSettle();
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadFonts();
    Directory('screens').createSync(recursive: true);
  });

  testWidgets('item detail, opened from a row in المخازن', (tester) async {
    await open(tester, seedLedger);

    // المخازن tab in the bottom bar.
    await tester.tap(find.text('المخزون').last);
    await tester.pumpAndSettle();

    // The row itself, the way a thumb reaches it.
    await tester.tap(find.text('أوجمنتين 1 جم'));
    await tester.pumpAndSettle();

    expect(find.text('حركة الصنف'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
    expect(find.text('87.50'), findsOneWidget);
    expect(find.text('62.00'), findsOneWidget);
    expect(find.textContaining('فاتورة بيع 4824'), findsOneWidget);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screens/flow-item.png'),
    );
  });

  saveFlowTests();

  testWidgets('add item, opened from the + in المخازن', (tester) async {
    await open(tester, null);

    await tester.tap(find.text('المخزون').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    expect(find.text('إضافة صنف'), findsOneWidget);
    expect(find.text('حفظ الصنف'), findsOneWidget);
    expect(find.text('الباركود'), findsOneWidget);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screens/flow-item-edit.png'),
    );
  });
}

/// The form writes what was typed, and refuses nothing it should accept.
void saveFlowTests() {
  testWidgets('the add form saves a new item', (tester) async {
    tester.view.physicalSize = const Size(kWidth * 2, kHeight * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final store = shopStore();
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const PharmacyApp(),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('المخزون').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    Future<void> fill(String row, String value) async {
      await tester.tap(find.text(row));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), value);
      await tester.tap(find.text('تم'));
      await tester.pumpAndSettle();
    }

    await fill('اسم الصنف', 'زوركال 10 مجم');
    await fill('شرائط في العلبة', '10');
    await fill('سعر الجمهور', '95.50');
    await fill('سعر الصيدلي', '70.00');
    await fill('حد الطلب', '5');
    await fill('تاريخ الصلاحية', '09/2027');

    await tester.tap(find.text('حفظ الصنف'));
    await tester.pumpAndSettle();

    // The code is the app's to choose, not the test's: it is read back from
    // the shelf by the name that was typed.
    final all = await store.allItems();
    final saved = all.where((i) => i.name == 'زوركال 10 مجم').firstOrNull;
    expect(saved, isNotNull);
    expect(saved!.name, 'زوركال 10 مجم');
    expect(saved.salesPrice, Money.parse('95.50'));
    expect(saved.costPrice, Money.parse('70.00'));
    expect(saved.parts, 10);
    expect(saved.minStockAlert, 5);
    expect(saved.expiryDate, '2027-09-01');
  });
}
