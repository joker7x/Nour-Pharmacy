import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/app.dart';
import 'package:pharmacy_app/data/providers.dart';

/// The three criticals from the second audit pass, pinned so they cannot come
/// back: a form row opens its own dialog, a saved invoice can be returned from
/// the archive, and saving a new item lands on the item.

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
          minStockAlert: 10,
          expiryDate: '2027-09-30',
        ),
      ],
    );

Future<ProviderContainer> open(WidgetTester tester,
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
    child: const PharmacyApp(),
  ));
  await tester.pumpAndSettle();
  // One router for the whole app: a test that follows another starts at the
  // counter, not on the page the last one left open.
  appRouter.go('/home');
  await tester.pumpAndSettle();
  return container;
}

Future<void> loadFonts() async {
  final plex = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    plex.addFont(
        Future.value(ByteData.view(File(file).readAsBytesSync().buffer)));
  }
  await plex.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  testWidgets('each price row opens its own dialog, not its neighbour',
      (tester) async {
    await open(tester);
    await tester.tap(find.text('المخزون').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('سعر الصيدلي'));
    await tester.pumpAndSettle();
    expect(find.text('سعر الصيدلي'), findsWidgets);
    expect(find.text('من المورد'), findsWidgets);

    await tester.enterText(find.byType(TextField), '70.00');
    await tester.tap(find.text('تم'));
    await tester.pumpAndSettle();
    expect(find.text('70.00'), findsOneWidget);

    await tester.tap(find.text('سعر الجمهور'));
    await tester.pumpAndSettle();
    expect(find.text('للمريض'), findsWidgets);
  });

  testWidgets('a new item saves and lands on the item, not a white page',
      (tester) async {
    final store = shop();
    await open(tester, store: store);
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
    await fill('تاريخ الصلاحية', '09/2027');

    await tester.tap(find.text('حفظ الصنف'));
    await tester.pumpAndSettle();

    final created = (await store.allItems()).where((i) => i.name == 'زوركال 10 مجم');
    expect(created, isNotEmpty);
    expect(find.text('زوركال 10 مجم'), findsWidgets);
    expect(find.textContaining('طلب من المورد'), findsOneWidget);
  });

  testWidgets('a saved invoice can be returned from the archive',
      (tester) async {
    final store = shop();
    final before = (await store.itemById(1))!.stripsOnHand;
    final at = DateTime.now();
    final saved = await SaveSale(store: store, clock: () => at)(SaleRequest(
      shiftId: 1,
      cashierName: 'د/محمد وجيه',
      at: at,
      lines: [SaleLineDraft(item: (await store.itemById(1))!, packs: 2)],
    ));
    await open(tester, store: store);
    await tester.tap(find.text('الفواتير').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('تعديل الفاتورة'), findsOneWidget);
    expect(find.text('مرتجع'), findsOneWidget);
    expect(find.text('إلغاء الفاتورة'), findsOneWidget);

    await tester.tap(find.text('مرتجع'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();

    expect((await store.ticketById(saved.ticket.id))!.status, 'returned');
    expect((await store.itemById(1))!.stripsOnHand, before);
    expect(find.textContaining('مرتجعة'), findsWidgets);
  });
}
