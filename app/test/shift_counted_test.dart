import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/more/shift_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';
import 'package:pharmacy_app/widgets/common.dart' show todayKey;

/// The cash he counted is kept as he types it, not only in the field.
void main() {
  testWidgets('the counted cash is still there when he comes back',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final store = MemoryPharmacyStore();
    final container =
        ProviderContainer(overrides: [storeProvider.overrideWithValue(store)]);
    addTearDown(container.dispose);

    Widget screen() => UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
              theme: buildTheme(kPalette), home: const ShiftScreen()),
        );

    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '4057.99');
    await tester.pumpAndSettle();

    final saved = (await store
        .appSettings())['shift.counted.${todayKey(DateTime.now())}'];
    expect(saved, isNotNull, reason: 'the count is written as he types');
    expect(saved!.replaceAll(',', ''), '4057.99');

    // He leaves the screen and comes back.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('4,057.99'), findsWidgets,
        reason: 'the number he counted through is still on the screen');
  });
}
