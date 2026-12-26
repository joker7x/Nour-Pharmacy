import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/inventory/inventory_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';
import 'package:pharmacy_app/widgets/common.dart' show todayKey;

/// F2: one chip row whose numbers are the rows behind them, a footer whose
/// money is what the filter selects (not what the screen shows), and a tap on
/// a row that opens the item.
Future<ProviderContainer> mount(WidgetTester tester) async {
  tester.view.physicalSize = const Size(392 * 2, 850 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final store = MemoryPharmacyStore(items: [
    for (var i = 0; i < 30; i++)
      Item(
        id: i + 1,
        itemCode: '${i + 1}',
        name: 'صنف ${i + 1}',
        parts: 10,
        salesPrice: Money.parse('10.00'),
        costPrice: Money.parse('7.00'),
        stockPacks: i < 10 ? 0 : 5,
        expiryDate: i >= 25 ? '2027-02-01' : '2029-01-01',
      ),
  ]);
  final container =
      ProviderContainer(overrides: [storeProvider.overrideWithValue(store)]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      theme: buildTheme(kPalette),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: InventoryScreen(),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  return container;
}

Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    arabic.addFont(Future.value(
        ByteData.view(File(file).readAsBytesSync().buffer)));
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

void main() {
  setUpAll(loadFonts);
  testWidgets('the chips carry the counts of the rows behind them',
      (tester) async {
    await mount(tester);
    expect(find.text('الكل'), findsOneWidget);
    // The chip, and the word on every row that is out of stock.
    expect(find.text('خلص'), findsWidgets);
    expect(find.text('قرب يخلص'), findsOneWidget);
    expect(find.text('بينتهي'), findsOneWidget);
    // The shelf is thirty items, so «الكل» says thirty.
    expect(find.text('30'), findsWidgets);
    // Five of them expire inside three months, so «بينتهي» says five.
    expect(find.text('5'), findsWidgets);
  });

  testWidgets('the footer totals the filter, not the visible rows',
      (tester) async {
    await mount(tester);
    // Twenty of the thirty carry five boxes at 10.00: the shelf is 1,000.00.
    expect(find.textContaining('1,000.00'), findsOneWidget);
    await tester.tap(find.text('بينتهي'));
    await tester.pumpAndSettle();
    // Five of them are expiring; the filter comes to 250.00 even though the
    // screen shows only a few rows.
    expect(find.textContaining('250.00'), findsOneWidget);
  });
}
