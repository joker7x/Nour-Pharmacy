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

/// جرد المخزون, the one money path nobody has watched: post a count that
/// differs from the shelf in both directions and read what it writes.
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

Item make(int id, String name, int packs) => Item(
      id: id,
      itemCode: '70000000000$id',
      name: name,
      parts: 10,
      salesPrice: Money.parse('50.00'),
      costPrice: Money.parse('30.00'),
      stockPacks: packs,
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
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  testWidgets('a count that differs both ways writes both directions',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    // Two on the shelf: one will be counted short, one counted over.
    final store = MemoryPharmacyStore(items: [
      make(1, 'أوجمنتين 1 جم', 24),
      make(2, 'كتافلام 50 مجم', 20),
    ]);
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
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
        home: const Directionality(
            textDirection: TextDirection.rtl, child: StockCountScreen()),
      ),
    ));
    await settle(tester);

    // Bring both items into the count.
    final search = find.byType(TextField).first;
    await tester.enterText(search, 'أوجمنتين');
    await settle(tester);
    await tester.tap(find.text('أوجمنتين 1 جم').last);
    await settle(tester);
    await tester.enterText(search, 'كتافلام');
    await settle(tester);
    await tester.tap(find.text('كتافلام 50 مجم').last);
    await settle(tester);

    // Count the first short (24 -> 21) and the second over (20 -> 26).
    final fields = find.byWidgetPredicate((w) =>
        w is TextField && w.decoration?.suffixText == 'علبة');
    print('COUNT rows=${fields.evaluate().length}');
    await tester.enterText(fields.at(0), '21');
    await settle(tester);
    await tester.enterText(fields.at(1), '26');
    await settle(tester);

    await tester.tap(find.text('حفظ الجرد'));
    await settle(tester);

    final one = (await store.itemById(1))!;
    final two = (await store.itemById(2))!;
    print('COUNT after: ${one.name}=${one.stockPacks} علبة · '
        '${two.name}=${two.stockPacks} علبة');
    for (final id in [1, 2]) {
      for (final m in await store.movementsForItem(id)) {
        print('COUNT movement item=$id ${m.refType} packs=${m.packsDelta} '
            'units=${m.unitsDelta} reason=${m.reason}');
      }
    }
    final texts = <String>[];
    for (final w in tester.widgetList<Text>(find.byType(Text))) {
      final d = w.data;
      if (d != null && d.trim().isNotEmpty) texts.add(d.trim());
    }
    print('COUNT screen: ${texts.where((t) => t.contains('اتحفظ')).join(' | ')}');

    expect(one.stockPacks, 21, reason: 'counted short takes three off');
    expect(two.stockPacks, 26, reason: 'counted over puts six on');
  });
}
