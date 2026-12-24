import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/app.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/inventory/item_edit_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// The auditor's worst finding, checked against the code that ships: does a tap
/// on a form row open that row's field, or the one above it?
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

Item _item() => Item(
      id: 1,
      itemCode: '6224000437435',
      name: 'أوجمنتين 1 جم',
      parts: 10,
      salesPrice: Money.parse('87.50'),
      costPrice: Money.parse('62.00'),
      stockPacks: 24,
      minStockAlert: 5,
      expiryDate: '2027-09-30',
    );

Widget _frame(Widget child, ProviderContainer container) =>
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

  testWidgets('a tap on سعر الصيدلي opens سعر الصيدلي, not the row above',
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

    await tester.pumpWidget(_frame(
      Builder(builder: (context) => ItemEditScreen(item: _item())),
      container,
    ));
    await settle(tester);

    await tester.tap(find.text('سعر الصيدلي'));
    await settle(tester);

    // Which field did the sheet open on?
    final opened = find.text('سعر الجمهور').evaluate().isNotEmpty;
    print('TAP cost row opened sales sheet: $opened');
    expect(find.text('سعر الصيدلي'), findsWidgets);

    await tester.enterText(find.byType(TextField).last, '70.00');
    await settle(tester);
    await tester.tap(find.text('تم'));
    await settle(tester);
    await tester.tap(find.text('حفظ الصنف'));
    await settle(tester);

    final saved = (await store.itemById(1))!;
    print('TAP after save: cost=${saved.costPrice.plain} '
        'sales=${saved.salesPrice.plain}');
    expect(saved.costPrice, Money.parse('70.00'),
        reason: 'the cost field took what he typed');
    expect(saved.salesPrice, Money.parse('87.50'),
        reason: 'the public price was not touched by a tap on the cost row');
  });
}
