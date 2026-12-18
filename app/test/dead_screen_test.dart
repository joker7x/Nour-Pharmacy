import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/data/shop_stats.dart';
import 'package:pharmacy_app/features/more/dead_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// An item that never sold has no last sale date, and the screen says that in
/// words. A day count is only ever printed when there is a day it came from:
/// 999 is the app's own plumbing and means nothing to a pharmacist.
void main() {
  Item unsold() => Item(
        id: 1,
        itemCode: '100001',
        name: 'أوجمنتين 1 جم',
        parts: 10,
        salesPrice: Money.parse('87.50'),
        costPrice: Money.parse('62.00'),
        stockPacks: 24,
        minStockAlert: 10,
        expiryDate: '2027-09-30',
      );

  test('a never-sold item carries no last sale date', () async {
    final store = MemoryPharmacyStore(items: [unsold()]);
    final stats = await ShopStats.load(store);

    final rows = stats.deadItems(DateTime(2026, 12, 18));

    expect(rows.length, 1);
    expect(rows.first.lastSale, isNull);
  });

  testWidgets('the واقفة screen says متباعش خالص for an item that never sold',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final store = MemoryPharmacyStore(items: [unsold()]);
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: buildTheme(kPalette),
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: DeadScreen(),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('متباعش خالص'), findsOneWidget);
    expect(find.textContaining('999'), findsNothing);
  });
}
