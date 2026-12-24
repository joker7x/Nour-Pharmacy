import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/inventory/item_edit_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// Editing one field must not quietly rewrite the whole item. Two ways it used
/// to: the page built a fresh row, which dropped the barcodes, the company, the
/// English name and the active substance the catalog had brought in; and it
/// wrote the stock it read when the page opened, which undid a sale that
/// happened while the page was open.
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

Item _item({int stock = 24}) => Item(
      id: 1,
      itemCode: '6224000437435',
      name: 'أوجمنتين 1 جم',
      englishName: 'Augmentin 1g',
      company: 'GSK',
      activeSubstance: 'Amoxicillin + Clavulanic acid',
      barcodes: const ['6224000437435', '6224000437442'],
      matchState: 'باركود',
      parts: 10,
      salesPrice: Money.parse('87.50'),
      costPrice: Money.parse('62.00'),
      stockPacks: stock,
      stockUnits: 3,
      minStockAlert: 5,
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

  testWidgets('a price edit keeps the barcode, the company and the stock',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final store = MemoryPharmacyStore();
    final item = _item();
    await store.upsertItem(item);
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    // He opens the item to change its price.
    await tester.pumpWidget(frame(ItemEditScreen(item: item), container));
    await settle(tester);

    // While the page is open, one box sells.
    await store.applyStockDeltas(
        [const StockDelta(itemId: 1, packsDelta: -1, unitsDelta: 0)]);
    await store.recordStockMovements([
      StockMovement(
        id: 'sale:1:9',
        itemId: 1,
        refType: 'sale',
        refId: 'sale-9',
        packsDelta: -1,
        unitsDelta: 0,
        at: DateTime.now().toIso8601String(),
      ),
    ]);

    // He types the new public price and saves.
    await tester.tap(find.text('سعر الجمهور'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, '95.00');
    await settle(tester);
    await tester.tap(find.text('تم'));
    await settle(tester);
    await tester.tap(find.text('حفظ الصنف'));
    await settle(tester);

    final saved = (await store.itemById(1))!;
    expect(saved.salesPrice, Money.parse('95.00'), reason: 'the price he typed');
    expect(saved.barcodes, ['6224000437435', '6224000437442'],
        reason: 'both barcodes are still on the item');
    expect(saved.company, 'GSK', reason: 'the company the catalog brought in');
    expect(saved.englishName, 'Augmentin 1g');
    expect(saved.activeSubstance, 'Amoxicillin + Clavulanic acid');
    expect(saved.matchState, 'باركود');
    expect(saved.stockPacks, 23, reason: 'the box that sold while the page was open');
    expect(saved.stockUnits, 3);
    expect(saved.rev, greaterThan(item.rev), reason: 'the edit is a new revision');
  });
}
