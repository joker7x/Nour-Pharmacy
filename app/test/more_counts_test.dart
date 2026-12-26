import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/more/more_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// A count that has not been read yet is a dash, never a zero.
void main() {
  testWidgets('المزيد shows no numbers before it has read them',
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
      child: MaterialApp(theme: buildTheme(kPalette), home: const MoreScreen()),
    ));
    // The first frame: the list is up, the numbers are not read yet.
    expect(find.text('0'), findsNothing,
        reason: 'a zero here says he has no shortages, which is not known yet');
    expect(find.text('—'), findsWidgets);

    await tester.pumpAndSettle();
    expect(find.text('—'), findsNothing);
  });
}
