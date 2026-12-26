import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/app.dart';
import 'package:pharmacy_app/data/providers.dart';

/// A sale made somewhere else reaches the cards on the counter.
void main() {
  testWidgets('the home cards read again after a sale elsewhere',
      (tester) async {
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
      child: const PharmacyApp(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('87.50'), findsNothing);

    // A sale, made by the use case directly — as another screen would.
    await container.read(saveSaleProvider)(SaleRequest(
      shiftId: 1,
      cashierName: 'د/محمد وجيه',
      at: DateTime.now(),
      lines: [SaleLineDraft(item: item, packs: 1)],
    ));
    await tester.pumpAndSettle();

    expect(find.text('87.50'), findsWidgets,
        reason: 'the counter still shows the sales before the last one');
  });
}
