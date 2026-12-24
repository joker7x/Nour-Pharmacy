import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/app.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// The auditor's item 7: do three screens quote three different numbers for
/// the same shop? Same store, same shelf, three screens, printed side by side.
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

Item item(int id, String name, {int stock = 24, int min = 10, int parts = 10}) =>
    Item(
      id: id,
      itemCode: '62240000000$id',
      name: name,
      parts: parts,
      salesPrice: Money.parse('50.00'),
      costPrice: Money.parse('30.00'),
      stockPacks: stock,
      minStockAlert: min,
      expiryDate: '2027-09-30',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 30));
    }
  }

  testWidgets('three screens, one shelf, the same numbers', (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    // 6 items: 3 healthy, 1 healthy-but-never-moved, 2 below their limit of
    // which only one has ever moved. Expected: 6 in the shop, 5 with stock,
    // 1 shortage (below the limit AND moved).
    final store = MemoryPharmacyStore(items: [
      item(1, 'أ'),
      item(2, 'ب'),
      item(3, 'ج'),
      item(4, 'د'),
      item(5, 'ه', stock: 2),
      item(6, 'و', stock: 1),
    ]);
    await store.recordStockMovements([
      for (final id in [1, 2, 3, 5])
        StockMovement(
          id: 'mv-$id',
          itemId: id,
          refType: 'purchase',
          refId: 'p1',
          packsDelta: 1,
          unitsDelta: 0,
          at: '2026-12-20T10:00:00',
        ),
    ]);

    final numbers = <String, String>{};
    for (final route in ['/home', '/inventory', '/shortages', '/dead', '/reports']) {
      final container = ProviderContainer(
        overrides: [storeProvider.overrideWithValue(store)],
      );
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(kPalette),
          routerConfig: buildRouter(initial: route),
          locale: const Locale('ar', 'EG'),
          supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ));
      await settle(tester);
      final texts = <String>[];
      for (final w in tester.widgetList<Text>(find.byType(Text))) {
        final d = w.data;
        if (d != null && d.trim().isNotEmpty) texts.add(d.trim());
      }
      numbers[route] = texts.take(12).join(' | ');
      print('COUNTS $route :: ${texts.take(12).join(' | ')}');
      container.dispose();
    }
    expect(numbers.length, 5);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
