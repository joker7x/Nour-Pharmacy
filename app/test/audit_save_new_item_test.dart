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

/// The auditor's item 2: after a new item is saved, does the app land on the
/// item it just made, or on a white page?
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

  Future<void> fill(WidgetTester tester, String row, String value) async {
    await tester.tap(find.text(row).first);
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, value);
    await settle(tester);
    await tester.tap(find.text('تم'));
    await settle(tester);
  }

  testWidgets('a new item saves, and the app does not go blank',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final store = MemoryPharmacyStore();
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    final router = buildRouter(initial: '/inventory');
    await tester.pumpWidget(UncontrolledProviderScope(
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
    ));
    await settle(tester);

    // The + on المخزون, the way he adds an item.
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await settle(tester);
    print('ROUTE after add: ${router.routerDelegate.currentConfiguration.uri}');

    await fill(tester, 'اسم الصنف', 'ديمو 500 مجم');
    await fill(tester, 'شرائط في العلبة', '10');
    await fill(tester, 'سعر الجمهور', '45.00');
    await fill(tester, 'سعر الصيدلي', '30.00');
    await fill(tester, 'الرصيد في الرف', '12');
    await fill(tester, 'تاريخ الصلاحية', '09/2027');

    await tester.tap(find.text('حفظ الصنف'));
    await settle(tester);
    await settle(tester);
    await settle(tester);

    final thrown = tester.takeException();
    final route = router.routerDelegate.currentConfiguration.uri.toString();
    final texts = <String>[];
    for (final w in tester.widgetList<Text>(find.byType(Text))) {
      final d = w.data;
      if (d != null && d.trim().isNotEmpty) texts.add(d.trim());
      if (texts.length >= 40) break;
    }
    final items = await store.allItems();
    print('ROUTE after save: $route');
    print('MATCHES: ' +
        router.routerDelegate.currentConfiguration.matches
            .map((m) => m.matchedLocation)
            .join(' > '));
    print('THREW: $thrown');
    print('TEXTS: ${texts.join(' | ')}');
    print('ITEMS: ${items.map((i) => '${i.id}:${i.name}:'
        '${i.stockPacks}/${i.parts}:code="${i.itemCode}"').join(', ')}');
    print('ON ITEM PAGE: '
        '${find.textContaining('طلب من المورد').evaluate().isNotEmpty}');
    print('EDIT FORM GONE: ${find.text('حفظ الصنف').evaluate().isEmpty}');
    expect(thrown, isNull);
    expect(items.length, 1);
    // No code is invented at save: an item made without one has none until he
    // taps «اعمل كود».
    expect(items.first.itemCode, isEmpty);
    expect(texts, isNotEmpty);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
