import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/inventory/item_edit_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// A save that cannot land must say so and keep what he typed. It used to leave
/// the button spinning with nothing said, and he backed out to the old values
/// and read it as the edit being undone.
class _FailingStore extends MemoryPharmacyStore {
  int attempts = 0;
  bool fail = false;

  @override
  Future<void> upsertItem(Item item) async {
    if (fail) {
      attempts += 1;
      throw StateError('database is locked');
    }
    return super.upsertItem(item);
  }
}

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
  testWidgets('a save that fails says why and keeps his typing', (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final store = _FailingStore();
    const item = Item(
      id: 1,
      itemCode: '6224009387014',
      name: 'IVYPRONT 120ML SYP',
      parts: 1,
      salesPrice: Money(4500),
      costPrice: Money(2963),
      stockPacks: 2,
      minStockAlert: 10,
      expiryDate: '2027-03-28',
    );
    await store.upsertItem(item);
    store.fail = true;

    final c = ProviderContainer(overrides: [storeProvider.overrideWithValue(store)]);
    addTearDown(c.dispose);

    await tester.pumpWidget(frame(ItemEditScreen(item: item), c));
    await tester.pumpAndSettle();

    await tester.tap(find.text('سعر الجمهور'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '47.00');
    await tester.pumpAndSettle();
    await tester.tap(find.text('تم'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('حفظ الصنف'));
    await tester.pumpAndSettle();

    expect(store.attempts, 1, reason: 'it tried');
    // The reason is on the screen, in his words.
    expect(find.textContaining('مقدرتش أحفظ'), findsOneWidget);
    // The page is still his: the typed price is in the field, not thrown away.
    expect(find.text('47.00'), findsWidgets);
    // And the button is back, so he can try again.
    expect(find.text('حفظ الصنف'), findsOneWidget);
  });
}
