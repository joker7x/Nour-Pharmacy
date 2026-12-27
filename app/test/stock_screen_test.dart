import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/data/seed.dart';
import 'package:pharmacy_app/features/inventory/inventory_screen.dart';
import 'package:pharmacy_app/features/inventory/item_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// المخزون carrying his own list: 2,243 rows, the four sections, and the
/// state chip on every row. Shot at the width his phone reports, 392.
const double kWidth = 392;
const double kHeight = 850;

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

  final root = Platform.environment['FLUTTER_ROOT'] ?? '/downloads/toolchain/flutter';
  final icons = File(
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    final bytes = icons.readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

Widget frame(Widget child, ProviderContainer container) {
  return UncontrolledProviderScope(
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
}

void main() {
  setUpAll(() async {
    await loadFonts();
    Directory('screens').createSync(recursive: true);
  });

  Future<ProviderContainer> mount(WidgetTester tester) async {
    tester.view.physicalSize = const Size(kWidth * 2, kHeight * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final store = MemoryPharmacyStore(items: const [], vendors: const []);
    // The asset comes off the real bundle, so it needs the real clock: inside
    // a widget test the fake one would never let the load finish.
    await tester.runAsync(() => loadStock(store));
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(frame(const InventoryScreen(), container));
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screens/$name.png'),
    );
  }

  testWidgets('his own stock, with the sections and the states', (tester) async {
    await mount(tester);
    await shot(tester, 'stock-real');
  });

  testWidgets('filtered to a section, from the filter sheet', (tester) async {
    await mount(tester);
    await tester.tap(find.byIcon(Icons.filter_list_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مستحضرات وعناية'));
    await tester.pumpAndSettle();
    await shot(tester, 'stock-section');
  });

  testWidgets('one item opened: parts, boxes and loose units', (tester) async {
    final container = await mount(tester);
    final items = await container.read(storeProvider).allItems();
    final abimol =
        items.firstWhere((item) => item.name.contains('ABIMOL 500MG 20TAB'));
    await tester.pumpWidget(frame(ItemScreen(item: abimol), container));
    await tester.pumpAndSettle();
    await shot(tester, 'stock-item');
  });

  testWidgets('the whole catalog, behind الكل', (tester) async {
    await mount(tester);
    await tester.tap(find.text('خلص').first);
    await tester.pumpAndSettle();
    await shot(tester, 'stock-empty');
    await tester.tap(find.text('الكل'));
    await tester.pumpAndSettle();
    await shot(tester, 'stock-all');
  });

  testWidgets('filtered to a state, from the filter sheet', (tester) async {
    await mount(tester);
    await tester.tap(find.byIcon(Icons.filter_list_rounded));
    await tester.pumpAndSettle();
    await shot(tester, 'stock-state-sheet');
    await tester.tap(find.text('راجع عدد العلبة').last);
    await tester.pumpAndSettle();
    await shot(tester, 'stock-state');
  });
}
