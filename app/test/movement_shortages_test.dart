import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/balance_text.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/data/shortages.dart';
import 'package:pharmacy_app/features/inventory/inventory_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// نواقص is movement, not the catalog: the screen starts empty, and only an
/// item an operation has touched can be short. An item he never touched is not
/// a shortage, however empty its shelf.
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
    final bytes = icons.readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

Item item({
  required int id,
  required String name,
  int packs = 0,
  int units = 0,
  int parts = 10,
  int limit = 5,
}) =>
    Item(
      id: id,
      itemCode: '10000$id',
      name: name,
      parts: parts,
      salesPrice: Money.parse('24.00'),
      costPrice: Money.parse('16.93'),
      stockPacks: packs,
      stockUnits: units,
      minStockAlert: limit,
      expiryDate: '2027-09-30',
    );

MemoryPharmacyStore shop() => MemoryPharmacyStore(
      items: [
        item(id: 1, name: 'أوجمنتين 1 جم', packs: 1),
        item(id: 2, name: 'زوركال 10 مجم'),
      ],
      vendors: const [],
    );

Widget frame(Widget child, ProviderContainer container) => UncontrolledProviderScope(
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
  setUpAll(loadFonts);

  test('an item he never touched is not a shortage, even at zero', () {
    final zero = item(id: 2, name: 'زوركال 10 مجم');
    expect(zero.stripsOnHand, 0);
    expect(zero.isBelowMin, isTrue);
    expect(isShortage(zero, const {}), isFalse);
  });

  test('a touched item under its limit is a shortage', () {
    final touched = item(id: 1, name: 'أوجمنتين 1 جم', packs: 1);
    expect(isShortage(touched, const {1}), isTrue);
  });

  test('a shelf below zero prints as one minus figure in red', () {
    final below = item(id: 3, name: 'بروفين 400', units: -3);
    expect(below.stripsOnHand, -3);
    final balance = balanceText(below);
    expect(balance.negative, isTrue);
    expect(balance.main, '-3');
    expect(balance.unit, 'شريط');
    expect(balance.tail, isNull);
  });

  test('a shelf with boxes and loose strips prints both', () {
    final balance = balanceText(item(id: 4, name: 'أوجمنتين', packs: 9, units: 1));
    expect(balance.negative, isFalse);
    expect(balance.main, '9');
    expect(balance.unit, 'علبة');
    expect(balance.tail, '+ 1 شريط');
  });

  testWidgets('the screen starts empty and fills after a sale', (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final store = shop();
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(frame(const InventoryScreen(), container));
    await tester.pumpAndSettle();

    // Nothing has happened yet: the catalog's empty shelves are not shortages.
    expect(find.text('نواقص 0'), findsOneWidget);

    // One box sold off the shelf, which leaves it under its own limit.
    await store.recordStockMovements([
      StockMovement(
        id: 'm1',
        itemId: 1,
        refType: 'sale',
        refId: 'ticket-1',
        packsDelta: -1,
        unitsDelta: 0,
        at: '2026-12-19T10:00:00',
      ),
    ]);
    await store.applyStockDeltas([
      StockDelta(itemId: 1, packsDelta: -1, unitsDelta: 0),
    ]);

    // Coming back to المخزون: the shelf reloads, and the tab fills.
    await tester.pumpWidget(frame(const SizedBox.shrink(), container));
    await tester.pumpAndSettle();
    await tester.pumpWidget(frame(const InventoryScreen(), container));
    await tester.pumpAndSettle();
    expect(find.text('نواقص 1'), findsOneWidget);

    await tester.tap(find.text('نواقص 1'));
    await tester.pumpAndSettle();
    expect(find.text('أوجمنتين 1 جم'), findsOneWidget);
    expect(find.text('زوركال 10 مجم'), findsNothing);
  });
}
