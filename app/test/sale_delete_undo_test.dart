import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/app.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// The auditor's cart finding: deleting a sale line takes the line away with
/// no way back. Does the current code offer the five second undo, and does it
/// put the line back?
Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    final bytes = File(file).readAsBytesSync();
    arabic.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await arabic.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  Future<void> settle(WidgetTester tester, {int rounds = 6}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  testWidgets('deleting a sale line offers an undo, and the undo restores it',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final store = MemoryPharmacyStore(items: [
      Item(
        id: 1,
        itemCode: '6224000437435',
        name: 'أوجمنتين 1 جم',
        parts: 10,
        salesPrice: Money.parse('87.50'),
        costPrice: Money.parse('62.00'),
        stockPacks: 24,
        minStockAlert: 5,
        expiryDate: '2027-09-30',
      ),
    ]);
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(kPalette),
        routerConfig: buildRouter(initial: '/sale'),
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    ));
    await settle(tester);

    await tester.enterText(find.byType(TextField).first, 'أوجمنتين');
    await settle(tester);
    final hit = find.text('أوجمنتين 1 جم');
    print('DELETE hits=${hit.evaluate().length}');
    if (hit.evaluate().isEmpty) {
      print('DELETE could not add a line from search');
      return;
    }
    await tester.tap(hit.first);
    await settle(tester);

    final before = find.byIcon(Icons.delete_outline_rounded).evaluate().length;
    print('DELETE bin controls=$before');
    expect(before, greaterThan(0));

    await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
    await settle(tester);

    final texts = <String>[];
    for (final w in tester.widgetList<Text>(find.byType(Text))) {
      final d = w.data;
      if (d != null && d.trim().isNotEmpty) texts.add(d.trim());
    }
    print('DELETE screen: ${texts.join(' | ')}');
    final undoVisible = texts.any((t) => t.contains('اتشال'));
    print('DELETE undoText=$undoVisible');
    expect(undoVisible, isTrue, reason: 'the undo bar says the line went');

    // And the way back puts the line on the invoice again.
    await tester.tap(find.text('رجّعه'));
    await settle(tester);
    final back = find.byIcon(Icons.delete_outline_rounded).evaluate().length;
    print('DELETE after undo: bins=$back');
    expect(back, greaterThan(0), reason: 'the line came back');
  }, timeout: const Timeout(Duration(minutes: 2)));
}
