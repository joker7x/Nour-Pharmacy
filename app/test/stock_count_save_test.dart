import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/more/stock_count_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// The count is taken over minutes and saved at the end. This is the case that
/// matters: the shelf moves while he is counting, and the save must not write
/// the old difference blind.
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

Item _item({int stock = 24, int parts = 10}) => Item(
      id: 1,
      itemCode: '6224000437435',
      name: 'أوجمنتين 1 جم',
      parts: parts,
      salesPrice: Money.parse('87.50'),
      costPrice: Money.parse('62.00'),
      stockPacks: stock,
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

  Future<void> count(WidgetTester tester, int value) async {
    await tester.enterText(find.byType(TextField).first, 'أوجمنتين');
    await settle(tester);
    await tester.tap(find.text('أوجمنتين 1 جم').last);
    await settle(tester);
    await tester.enterText(find.byType(TextField).at(1), '$value');
    await settle(tester);
  }

  testWidgets('a sale between the count and the save is not overwritten',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final store = MemoryPharmacyStore();
    await store.upsertItem(_item());
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(frame(const StockCountScreen(), container));
    await settle(tester);
    // He counts 15 where the app says 24: a difference of -9.
    await count(tester, 15);

    // While the page is open, one box sells. The ledger now says 23.
    await store.applyStockDeltas([const StockDelta(itemId: 1, packsDelta: -1, unitsDelta: 0)]);
    await store.recordStockMovements([
      StockMovement(
        id: 'sale:1:1',
        itemId: 1,
        refType: 'sale',
        refId: 'sale-1',
        packsDelta: -1,
        unitsDelta: 0,
        at: DateTime.now().toIso8601String(),
      ),
    ]);

    await tester.tap(find.text('حفظ الجرد'));
    await settle(tester);

    // 23 - 9 = 14: the fifteen he counted, minus the box that left after.
    final after = await store.itemById(1);
    expect(after!.stockPacks, 14);

    // The correction is one movement of its own, and the sale is still there.
    final movements = await store.movementsForItem(1);
    final counted =
        movements.where((row) => row.refType == 'adjust').toList();
    expect(counted.length, 1);
    expect(counted.single.packsDelta, -9);
    expect(counted.single.reason, 'جرد');
    expect(movements.where((row) => row.refType == 'sale').length, 1);

    // And he is told the row moved under him, not just «saved».
    expect(find.textContaining('اتغيّر بعد ما عدّيته'), findsOneWidget);
    expect(find.textContaining('كان 24، بقى 23'), findsOneWidget);
  });

  testWidgets('a correction that would go negative is refused and named',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final store = MemoryPharmacyStore();
    await store.upsertItem(_item(stock: 24));
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(frame(const StockCountScreen(), container));
    await settle(tester);
    await count(tester, 20); // -4 against the 24 he saw

    // Everything on the shelf leaves before he saves.
    await store.applyStockDeltas([const StockDelta(itemId: 1, packsDelta: -24, unitsDelta: 0)]);

    await tester.tap(find.text('حفظ الجرد'));
    await settle(tester);

    expect((await store.itemById(1))!.stockPacks, 0, reason: 'nothing written');
    expect((await store.movementsForItem(1)).where((row) => row.refType == 'adjust'),
        isEmpty);
    expect(find.textContaining('مفيش حاجة اتحفظت'), findsOneWidget);
  });
}
