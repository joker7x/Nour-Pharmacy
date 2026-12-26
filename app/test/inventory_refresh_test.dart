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

/// A sale made elsewhere changes what the shelf says, without moving his place.
void main() {
  setUpAll(() async {
    final arabic = FontLoader('IBM Plex Sans Arabic');
    for (final file in const [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ]) {
      arabic.addFont(
          Future.value(ByteData.view(File(file).readAsBytesSync().buffer)));
    }
    await arabic.load();
  });

  testWidgets('a sale elsewhere moves the count on the shelf', (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final item = Item(
      id: 1,
      itemCode: '100001',
      name: 'أوجمنتين 1 جم',
      parts: 10,
      salesPrice: Money.parse('87.50'),
      costPrice: Money.parse('62.00'),
      stockPacks: 24,
    );
    final store = MemoryPharmacyStore(items: [item]);
    final container =
        ProviderContainer(overrides: [storeProvider.overrideWithValue(store)]);
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
          theme: buildTheme(kPalette), home: const InventoryScreen()),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('24'), findsWidgets);

    // A sale, made by the use case directly, as another screen would.
    await container.read(saveSaleProvider)(SaleRequest(
      shiftId: 1,
      cashierName: 'د/محمد وجيه',
      at: DateTime.now(),
      lines: [SaleLineDraft(item: item, packs: 2)],
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // Two packs gone: the row has to say 22, not 24.
    final shelf = await store.itemsPage(offset: 0, limit: 60);
    expect(shelf.single.stockPacks, 22);
    expect(find.textContaining('22'), findsWidgets,
        reason: 'the shelf reads the new count without being reopened');
  });
}
