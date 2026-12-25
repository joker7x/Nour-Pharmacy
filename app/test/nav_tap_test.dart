import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';
import 'package:pharmacy_app/widgets/nav.dart';

/// The bar has to move him. A tap on a destination lands on that destination,
/// in a real touch sequence — the check that would have caught a dead bar.
void main() {
  testWidgets('a tap on a destination moves to it', (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    const routes = ['/home', '/sale', '/inventory', '/invoices', '/more'];
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        for (final route in routes)
          GoRoute(
            path: route,
            builder: (_, __) => Scaffold(
              body: Center(child: Text('صفحة $route')),
              bottomNavigationBar:
                  AppNavBar(active: routes.indexOf(route)),
            ),
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: ProviderContainer(
          overrides: [storeProvider.overrideWithValue(MemoryPharmacyStore())]),
      child: MaterialApp.router(
        theme: buildTheme(kPalette),
        routerConfig: router,
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('صفحة /home'), findsOneWidget);

    await tester.tap(find.text('المخزون'));
    await tester.pumpAndSettle();
    expect(find.text('صفحة /inventory'), findsOneWidget,
        reason: 'a tap on المخزون did not move the app');

    await tester.tap(find.text('الفواتير'));
    await tester.pumpAndSettle();
    expect(find.text('صفحة /invoices'), findsOneWidget);
  });
}
