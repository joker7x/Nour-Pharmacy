import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/app.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/data/revision.dart';

/// The header is not a snapshot of the launch: the name he types in الإعدادات
/// and the shift number that moves when a shift is closed both reach home and
/// المزيد while they are still mounted behind those screens.
void main() {
  testWidgets('the header takes a new shop name and a new shift number',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final store = MemoryPharmacyStore();
    await store.setAppSetting('shop_name', 'صيدلية النور');
    final container =
        ProviderContainer(overrides: [storeProvider.overrideWithValue(store)]);
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const PharmacyApp(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('صيدلية النور · وردية رقم 1'), findsOneWidget);

    // A shift is closed, which makes the open one number two.
    await store.insertShiftIfAbsent(Shift(
      id: 'shift-2026-12-25',
      number: 1,
      date: '2026-12-25',
      openedAt: '2026-12-25',
      closedAt: '23:00',
      cashierName: 'د/محمد وجيه',
      sales: Money.parse('1200.00'),
      returns: Money.zero,
      expenses: Money.zero,
      opening: Money.zero,
      expected: Money.parse('1200.00'),
      counted: Money.parse('1200.00'),
    ));
    container.read(headerRevisionProvider).bump();
    await tester.pumpAndSettle();
    expect(find.text('صيدلية النور · وردية رقم 2'), findsOneWidget);

    // The name he types in الإعدادات.
    await store.setAppSetting('shop_name', 'صيدلية الفجر');
    container.read(headerRevisionProvider).bump();
    await tester.pumpAndSettle();
    expect(find.text('صيدلية الفجر · وردية رقم 2'), findsOneWidget);
  });
}
