import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/native.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/inventory/item_edit_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

Widget frame(Widget child, ProviderContainer c) => UncontrolledProviderScope(
      container: c,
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
  testWidgets('editing his IVYPRONT item on the real store', (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final dir = Directory.systemTemp.createTempSync('editrepro');
    final store = DriftPharmacyStore(PharmacyDatabase.open(dir.path));
    final item = const Item(
      id: 14184,
      itemCode: '6224009387014',
      name: 'IVYPRONT 120ML SYP',
      parts: 1,
      salesPrice: Money(2963),
      costPrice: Money(2200),
      stockPacks: 2,
      minStockAlert: 10,
      expiryDate: '2027-03',
      barcodes: ['6224009387014'],
      category: 'أدوية',
      form: 'Syrup',
      rev: 1,
    );
    await store.upsertItem(item);

    final c = ProviderContainer(overrides: [storeProvider.overrideWithValue(store)]);
    addTearDown(c.dispose);

    await tester.pumpWidget(frame(ItemEditScreen(item: item), c));
    await tester.pumpAndSettle();

    // He changes the public price.
    await tester.tap(find.text('سعر الجمهور'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '47.00');
    await tester.pumpAndSettle();
    await tester.tap(find.text('تم'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('حفظ الصنف'));
    await tester.pumpAndSettle();

    final saved = (await store.itemById(14184))!;
    print('SAVED price=${saved.salesPrice.piasters} limit=${saved.minStockAlert} rev=${saved.rev}');
    expect(saved.salesPrice, Money.parse('47.00'));
  });
}
