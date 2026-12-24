import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/features/purchase/purchase_controller.dart';
import 'package:pharmacy_app/features/purchase/purchase_line_sheet.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// The line sheet at the size his phone reports: both buttons inside the
/// glass, with the keyboard up as well.
Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    final bytes = File(file).readAsBytesSync();
    arabic.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await arabic.load();
  final root =
      Platform.environment['FLUTTER_ROOT'] ?? '/downloads/toolchain/flutter';
  final icons = File(
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
    await loader.load();
  }
}

Item abimol() => Item(
      id: 1,
      itemCode: '6221045000341',
      name: 'ABIMOL 500MG 20TAB',
      parts: 2,
      salesPrice: Money.parse('24.00'),
      costPrice: Money.parse('16.93'),
      stockPacks: 9,
      stockUnits: 1,
      minStockAlert: 10,
      expiryDate: '2026-11-30',
    );

void main() {
  setUpAll(loadFonts);

  testWidgets('both buttons sit inside the sheet at 392x850', (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    Money? saved;
    String? savedExpiry;
    var removed = false;

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(kPalette),
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: LayoutBuilder(builder: (context, c) {
            debugPrint('SHEET CONSTRAINTS: $c');
            return Align(
            alignment: Alignment.bottomCenter,
            child: PurchaseLineSheet(
              input: PurchaseLineInput(item: abimol()),
              onSave: (price, expiry, discount) {
                saved = price;
                savedExpiry = expiry;
              },
              onRemove: () => removed = true,
            ),
          );
          }),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // The catalog's own date is in the field, and says where it came from.
    expect(find.text('من الكتالوج'), findsOneWidget);
    expect(find.text('11/2026'), findsOneWidget);

    final done = tester.getRect(find.text('تم'));
    final clear = tester.getRect(find.text('مسح الصنف'));
    expect(done.bottom, lessThan(850), reason: '«تم» inside the screen');
    expect(clear.bottom, lessThan(850), reason: '«مسح الصنف» inside the screen');

    // What he types is a month and a year, and the field says so while the
    // digits are still going in.
    await tester.enterText(find.byType(TextField).last, '1/2029');
    await tester.pumpAndSettle();
    expect(find.text('01/2029'), findsOneWidget);
    expect(find.text('من الكتالوج'), findsNothing);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screens/purchase-line-sheet.png'),
    );

    await tester.tap(find.text('تم'));
    await tester.pumpAndSettle();
    expect(saved, Money.parse('24.00'));
    expect(savedExpiry, '2029-01');
    expect(removed, isFalse);
  });

  testWidgets('the keyboard does not push the buttons off the glass',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(kPalette),
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: MediaQuery(
        data: const MediaQueryData(size: Size(392, 850), viewInsets: EdgeInsets.only(bottom: 300)),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: PurchaseLineSheet(
                input: PurchaseLineInput(item: abimol()),
                onSave: (_, __, ___) {},
                onRemove: () {},
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final done = tester.getRect(find.text('تم'));
    expect(done.bottom, lessThan(850 - 300 + 1),
        reason: '«تم» stays above the keyboard');
  });

  testWidgets('a percent typed where the boxes are typed prices the line',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    LineDiscount? savedDiscount;
    Money? savedPrice;

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(kPalette),
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: PurchaseLineSheet(
            input: PurchaseLineInput(
                item: abimol(), packs: 5, publicPrice: Money.parse('78.00')),
            onSave: (price, expiry, discount) {
              savedPrice = price;
              savedDiscount = discount;
            },
            onRemove: () {},
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // Five boxes at 78 with 25% off: the pharmacist pays 292.50, and the sheet
    // says so before he confirms.
    await tester.enterText(find.byType(TextField).at(1), '25');
    await tester.pumpAndSettle();
    expect(find.text('إجمالي السطر 292.50'), findsOneWidget);

    await tester.tap(find.text('تم'));
    await tester.pumpAndSettle();
    expect(savedDiscount?.isPercent, isTrue);
    expect(savedDiscount?.plain, '25');
    expect(savedPrice?.plain, '78.00');
  });
}
