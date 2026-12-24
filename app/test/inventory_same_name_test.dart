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

/// Two medicines with one name, two prices, two companies. The row has to say
/// which is which without him opening either.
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

  testWidgets('two items, one name, two companies: the row says which is which',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    Item make(int id, String company, String price, int parts, String barcode) =>
        Item(
          id: id,
          itemCode: barcode,
          name: 'ديلتاتاف 250 مجم',
          company: company,
          parts: parts,
          salesPrice: Money.parse(price),
          costPrice: Money.parse('40.00'),
          stockPacks: 7,
          minStockAlert: 10,
          expiryDate: '2027-09-30',
          barcodes: [barcode],
        );

    final store = MemoryPharmacyStore(items: [
      make(1, 'شركة النيل للأدوية', '70.52', 10, '6224000111111'),
      make(2, 'مصنع الدلتا', '100.28', 20, '6224000222222'),
    ]);
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(kPalette),
        routerConfig: buildRouter(initial: '/inventory'),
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
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 40));
    }

    final texts = <String>[];
    for (final w in tester.widgetList<Text>(find.byType(Text))) {
      final d = w.data;
      if (d != null && d.trim().isNotEmpty) texts.add(d.trim());
    }
    print('SAME-NAME screen: ${texts.join(' | ')}');
    expect(find.text('ديلتاتاف 250 مجم'), findsNWidgets(2));
    expect(texts.where((t) => t.contains('شركة النيل')).isNotEmpty, isTrue);
    expect(texts.where((t) => t.contains('مصنع الدلتا')).isNotEmpty, isTrue);
    expect(texts.where((t) => t.contains('6224000111111')).isNotEmpty, isTrue);
    expect(texts.where((t) => t.contains('6224000222222')).isNotEmpty, isTrue);
  });
}
