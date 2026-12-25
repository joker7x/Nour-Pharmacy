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

/// The auditor's sequence, driven through the screens: sell something, pay,
/// land on the receipt, start a new sale, and search for a name that is on the
/// shelf. If the search comes back empty, the second sale of every shift is
/// unsearchable.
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

Item make(int id, String name, String price, int packs, int parts) => Item(
      id: id,
      itemCode: '70000000000$id',
      name: name,
      parts: parts,
      salesPrice: Money.parse(price),
      costPrice: Money.parse('40.00'),
      stockPacks: packs,
      minStockAlert: 5,
      expiryDate: '2027-09-30',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  Future<void> settle(WidgetTester tester, {int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  testWidgets('search still finds the shelf after a sale is paid', (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final store = MemoryPharmacyStore(items: [
      make(1, 'نوفالين قطرة', '59.81', 49, 8),
      make(2, 'أوجمنتين 1 جم', '87.50', 12, 10),
    ]);
    final container = ProviderContainer(
      overrides: [
        storeProvider.overrideWithValue(store),
        shiftIdProvider.overrideWith((ref) => 1),
      ],
    );
    addTearDown(container.dispose);

    final router = buildRouter(initial: '/sale');
    Widget frame() => UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: buildTheme(kPalette),
            routerConfig: router,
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
        );

    await tester.pumpWidget(frame());
    await settle(tester);

    Future<void> typeAndCheck(String query, String expected) async {
      final field = find.byType(TextField).first;
      await tester.enterText(field, query);
      await settle(tester);
      final found = find.text(expected).evaluate().length;
      final texts = <String>[];
      for (final w in tester.widgetList<Text>(find.byType(Text))) {
        final d = w.data;
        if (d != null && d.trim().isNotEmpty) texts.add(d.trim());
      }
      print('SEARCH "$query" -> found=$found :: ${texts.take(8).join(' | ')}');
      expect(found, greaterThan(0), reason: 'search for $query found nothing');
    }

    await typeAndCheck('نوفالين', 'نوفالين قطرة');

    // Add the line, then pay it.
    await tester.tap(find.text('نوفالين قطرة').first);
    await settle(tester);
    final pay = find.textContaining('الدفع ·');
    print('SEARCH pay button=${pay.evaluate().length}');
    await tester.tap(pay.first);
    await settle(tester);

    await tester.tap(find.textContaining('بالضبط').first);
    await settle(tester);
    await tester.tap(find.textContaining('تم البيع ·').first);
    // The sheet closes, then the receipt opens: settle the frames rather than
    // counting them by hand.
    await tester.pumpAndSettle();
    print('SEARCH after pay route=${router.routerDelegate.currentConfiguration.matches.map((m) => m.matchedLocation).join(' > ')}');

    // Back to a new sale, the way the receipt offers it.
    final fresh = find.text('بيع جديد');
    print('SEARCH new-sale button=${fresh.evaluate().length}');
    if (fresh.evaluate().isNotEmpty) {
      await tester.tap(fresh.first);
      await settle(tester);
    }
    print('SEARCH route now=${router.routerDelegate.currentConfiguration.matches.map((m) => m.matchedLocation).join(' > ')}');

    // The second sale of the shift, same query.
    await typeAndCheck('نوفالين', 'نوفالين قطرة');
    await typeAndCheck('أوجمنتين', 'أوجمنتين 1 جم');
  }, timeout: const Timeout(Duration(minutes: 2)));
}
