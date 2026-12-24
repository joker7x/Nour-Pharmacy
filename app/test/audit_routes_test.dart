import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:pharmacy_app/app.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';
import 'package:pharmacy_app/data/providers.dart';

/// Pass one of the audit: every screen the app can reach, walked as he would
/// reach it, with a shop that has data and with a shop that has none. A screen
/// that throws, or that shows nothing at all on an empty shop, is a finding.
const List<String> routes = [
  '/home',
  '/sale',
  '/cash',
  '/receipt',
  '/purchase',
  '/purchase-archive',
  '/invoices',
  '/inventory',
  '/item',
  '/item-history',
  '/item-edit',
  '/more',
  '/shortages',
  '/expiry',
  '/dead',
  '/suppliers',
  '/customers',
  '/shift',
  '/reports',
  '/settings',
  '/customer',
  '/returns',
  '/invoice-labels',
  '/stock-count',
  '/fast-movers',
  '/label',
];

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

Item item(int id, String name, String cost, String price,
        {int stock = 24, int parts = 10}) =>
    Item(
      id: id,
      itemCode: '10000$id',
      name: name,
      parts: parts,
      salesPrice: Money.parse(price),
      costPrice: Money.parse(cost),
      stockPacks: stock,
      minStockAlert: 10,
      expiryDate: '2027-09-30',
    );

MemoryPharmacyStore fullStore() => MemoryPharmacyStore(
      items: [
        item(1, 'أوجمنتين 1 جم', '62.00', '87.50'),
        item(2, 'كتافلام 50 مجم', '18.00', '24.00'),
        item(3, 'فولتارين إيمولجيل', '34.00', '46.00', stock: 0),
      ],
      vendors: [const Vendor(id: 1, name: 'ابن سينا للتوزيع')],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  Future<void> walk(WidgetTester tester, String shop) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    for (final route in routes) {
      final store = shop == 'full' ? fullStore() : MemoryPharmacyStore();
      final container = ProviderContainer(
        overrides: [storeProvider.overrideWithValue(store)],
      );
      // A router and a tree of its own, starting on this route: the audit
      // reads the screen it asked for, not the one it came from.
      await tester.pumpWidget(
        UncontrolledProviderScope(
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
        ),
      );
      await settle(tester);
      final error = tester.takeException();

      // What the screen actually says: the first few pieces of text on it.
      final texts = <String>[];
      for (final widget in tester.widgetList<Text>(find.byType(Text))) {
        final data = widget.data;
        if (data != null && data.trim().isNotEmpty) texts.add(data.trim());
        if (texts.length >= 3) break;
      }
      final label = error == null ? 'ok' : 'THREW';
      print('AUDIT [$shop] $route $label '
          'texts=${texts.join(' | ')}'
          '${error == null ? '' : ' error=${error.toString().split('\n').first}'}');
      container.dispose();
    }
  }

  testWidgets('every route, on a shop with data', (tester) async {
    await walk(tester, 'full');
  }, timeout: const Timeout(Duration(minutes: 4)));

  testWidgets('every route, on an empty shop', (tester) async {
    await walk(tester, 'empty');
  }, timeout: const Timeout(Duration(minutes: 4)));
}
