import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/app.dart';
import 'package:pharmacy_app/features/inventory/item_edit_screen.dart';
import 'package:pharmacy_app/features/purchase/purchase_controller.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// A barcode belongs to one product. Adding one that another item already
/// answers to must stop at the page, by name, before anything is written.
Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    final bytes = File(file).readAsBytesSync();
    arabic.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await arabic.load();
}

Widget frame(Widget child, ProviderContainer container) =>
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(kPalette),
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Directionality(textDirection: TextDirection.rtl, child: child),
      ),
    );

Item item({required int id, required String code, required String name, List<String> barcodes = const []}) =>
    Item(
      id: id,
      itemCode: code,
      name: name,
      barcodes: barcodes,
      parts: 1,
      salesPrice: Money.parse('50.00'),
      costPrice: Money.parse('35.00'),
      stockPacks: 5,
      expiryDate: '2027-09-30',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 30));
    }
  }

  Future<ProviderContainer> open(WidgetTester tester, Item target) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final store = MemoryPharmacyStore();
    await store.upsertItem(target);
    await store.upsertItem(item(id: 2, code: 'B1', name: 'كتافلام 50 مجم', barcodes: const ['222']));
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(frame(ItemEditScreen(item: target), container));
    await settle(tester);
    return container;
  }

  testWidgets('a code another item owns is refused by name, and nothing saves',
      (tester) async {
    final target = item(id: 1, code: 'A1', name: 'أوجمنتين', barcodes: const ['111']);
    final container = await open(tester, target);
    final store = container.read(storeProvider);

    await tester.enterText(find.widgetWithText(TextField, 'باركود جديد'), '222');
    await tester.tap(find.text('أضف'));
    await settle(tester);

    expect(find.textContaining('كتافلام 50 مجم'), findsWidgets,
        reason: 'the other item is named');
    expect(find.textContaining('B1'), findsWidgets,
        reason: 'and its own code');
    // Nothing was added to the list, and the shelf is untouched.
    expect((await store.itemById(1))!.barcodes, ['111']);
    expect((await store.itemById(2))!.barcodes, ['222']);
  });

  testWidgets('a free code is added and saved with the others', (tester) async {
    final target = item(id: 1, code: 'A1', name: 'أوجمنتين', barcodes: const ['111']);
    final container = await open(tester, target);
    final store = container.read(storeProvider);

    await tester.enterText(find.widgetWithText(TextField, 'باركود جديد'), '999');
    await tester.tap(find.text('أضف'));
    await settle(tester);
    await tester.tap(find.text('حفظ الصنف'));
    await settle(tester);

    final saved = (await store.itemById(1))!;
    expect(saved.barcodes, ['A1', '111', '999']);
    expect(saved.itemCode, 'A1');
    // The scanner finds it by the new code.
    expect((await store.itemByCode('999'))!.id, 1);
  });

  testWidgets('a long press on an invoice line opens the item editor',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final store = MemoryPharmacyStore();
    final target = item(id: 1, code: 'A1', name: 'أوجمنتين', barcodes: const ['111']);
    await store.upsertItem(target);
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const PharmacyApp(),
    ));
    await settle(tester);
    await tester.tap(find.text('المشتريات').last);
    await settle(tester);

    container.read(purchaseControllerProvider.notifier).addItem(target);
    await settle(tester);
    expect(find.text('أوجمنتين'), findsWidgets);

    await tester.longPress(find.text('أوجمنتين').last);
    await settle(tester);
    expect(find.text('تعديل الصنف'), findsOneWidget,
        reason: 'the same editor the shelf opens');
  });

  testWidgets('a code can be taken off the item', (tester) async {
    final target = item(id: 1, code: 'A1', name: 'أوجمنتين',
        barcodes: const ['111', '333']);
    final container = await open(tester, target);
    final store = container.read(storeProvider);

    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await settle(tester);
    await tester.tap(find.text('حفظ الصنف'));
    await settle(tester);

    final saved = (await store.itemById(1))!;
    expect(saved.barcodes, ['A1', '111']);
  });
}
