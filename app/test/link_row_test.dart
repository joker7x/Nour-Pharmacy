import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/data/sync/sync_engine.dart';
import 'package:pharmacy_app/features/boot/login_screen.dart';
import 'package:pharmacy_app/features/more/settings_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// One row in settings, two states: «اربط الصيدلية بالسيرفر» while the phone
/// is not linked, and «المزامنة» once it is. Backing out of the link screen
/// leaves the phone exactly as it was.
Future<void> openSettings(WidgetTester tester, MemoryPharmacyStore store) async {
  tester.view.physicalSize = const Size(392 * 2, 850 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      theme: buildTheme(kPalette),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: SettingsScreen(),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a phone with data and no shop shows the link row', (tester) async {
    final store = MemoryPharmacyStore(items: [
      Item(
        id: 1,
        itemCode: '1',
        name: 'صنف',
        parts: 10,
        salesPrice: Money.parse('10.00'),
        costPrice: Money.parse('7.00'),
        stockPacks: 3,
      ),
    ]);
    await openSettings(tester, store);
    await tester.scrollUntilVisible(find.text('اربط الصيدلية بالسيرفر'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('اربط الصيدلية بالسيرفر'), findsOneWidget);
    expect(find.text('المزامنة'), findsNothing);
  });

  testWidgets('a linked phone shows the mirror on the same row', (tester) async {
    final store = MemoryPharmacyStore();
    await store.setSyncValue(SyncEngine.tokenKey, 'tok');
    await store.setSyncValue(SyncEngine.shopIdKey, 'shop-1');
    await store.setSyncValue(SyncEngine.phoneKey, '01000000000');
    await openSettings(tester, store);
    await tester.scrollUntilVisible(find.text('المزامنة'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('المزامنة'), findsOneWidget);
    expect(find.text('اربط الصيدلية بالسيرفر'), findsNothing);
  });

  testWidgets('backing out of the link screen links nothing', (tester) async {
    final store = MemoryPharmacyStore(items: [
      Item(
        id: 1,
        itemCode: '1',
        name: 'صنف',
        parts: 10,
        salesPrice: Money.parse('10.00'),
        costPrice: Money.parse('7.00'),
        stockPacks: 3,
      ),
    ]);
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
        overrides: [storeProvider.overrideWithValue(store)]);
    addTearDown(container.dispose);
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __) => const LoginScreen(embedded: true)),
      GoRoute(path: '/after', builder: (_, __) => const SizedBox()),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: buildTheme(kPalette),
        routerConfig: router,
      ),
    ));
    await tester.pumpAndSettle();
    // The same first-run screen, with the phone's data promised, not taken.
    expect(find.text('أنشئ صيدليتي بالداتا اللي على الموبايل'), findsOneWidget);
    expect(find.text('ادخل'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_forward_ios_rounded));
    await tester.pumpAndSettle();
    expect(await store.syncValue(SyncEngine.tokenKey), isNull);
    expect(await store.syncValue(SyncEngine.fullPushKey), isNull);
    expect(await store.syncValue(SyncEngine.shopIdKey), isNull);
    expect((await store.allItems()).length, 1);
  });
}
