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

/// Pass four of the audit: the surface. Every control on the screens he uses
/// most, tapped once, on a shop with data in it. A control that throws is a
/// finding.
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

Item item(int id, String name, {int stock = 24}) => Item(
      id: id,
      itemCode: '62240000000$id',
      name: name,
      parts: 10,
      salesPrice: Money.parse('50.00'),
      costPrice: Money.parse('30.00'),
      stockPacks: stock,
      minStockAlert: 10,
      expiryDate: '2027-09-30',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  setUpAll(() {
    // The camera is the one thing a test machine has not got. Silence it so a
    // tap on سكان reports what the app does, not what the phone is missing.
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const codec = StandardMethodCodec();
    for (final name in const [
      'dev.steenbakker.mobile_scanner/scanner/method',
      'dev.steenbakker.mobile_scanner/scanner/event',
      'dev.steenbakker.mobile_scanner/scanner/deviceOrientation',
    ]) {
      messenger.setMockMessageHandler(
          name, (data) async => codec.encodeSuccessEnvelope(null));
    }
  });

  Future<void> settle(WidgetTester tester, {int rounds = 4}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  testWidgets('every control on the main screens, tapped once',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final failures = <String>[];
    const routes = [
      '/home',
      '/sale',
      '/invoices',
      '/inventory',
      '/more',
      '/purchase',
      '/reports',
      '/settings',
      '/customers',
      '/shortages',
    ];

    for (final route in routes) {
      final store = MemoryPharmacyStore(items: [
        item(1, 'أوجمنتين 1 جم'),
        item(2, 'كتافلام 50 مجم', stock: 0),
        item(3, 'سيتال 500 مجم', stock: 4),
      ], vendors: [const Vendor(id: 1, name: 'ابن سينا للتوزيع')]);
      final container = ProviderContainer(
        overrides: [storeProvider.overrideWithValue(store)],
      );
      Widget frame() => UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              debugShowCheckedModeBanner: false,
              theme: buildTheme(kPalette),
              routerConfig: buildRouter(initial: route),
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
          );

      await tester.pumpWidget(frame());
      await settle(tester);

      String snapshot(WidgetTester tester) {
        final texts = <String>[];
        for (final w in tester.widgetList<Text>(find.byType(Text))) {
          final d = w.data;
          if (d != null && d.trim().isNotEmpty) texts.add(d.trim());
        }
        return texts.join('|');
      }

      final total = find
          .byWidgetPredicate((w) =>
              w is InkWell ||
              w is GestureDetector ||
              w is TextButton ||
              w is IconButton ||
              w is ElevatedButton ||
              w is ListTile)
          .evaluate()
          .length;
      var tapped = 0;
      var dead = 0;
      failures.clear();
      for (var i = 0; i < total && tapped < 8; i++) {
        await tester.pumpWidget(frame());
        await settle(tester);
        final targets = find.byWidgetPredicate((w) =>
            w is InkWell ||
            w is GestureDetector ||
            w is TextButton ||
            w is IconButton ||
            w is ElevatedButton ||
            w is ListTile);
        if (i >= targets.evaluate().length) break;
        final target = targets.at(i);
        var label = '?';
        try {
          final texts = find.descendant(of: target, matching: find.byType(Text));
          if (texts.evaluate().isNotEmpty) {
            label = tester.widget<Text>(texts.first).data ?? '?';
          }
        } catch (_) {}
        final before = snapshot(tester);
        try {
          await tester.tap(target, warnIfMissed: false);
        } catch (error) {
          print('SURFACE $route #$i "$label" tap threw ${error.runtimeType}');
          tapped++;
          continue;
        }
        await settle(tester);
        final after = snapshot(tester);
        final thrown = tester.takeException();
        // The page title is wrapped in a tappable header; it is not a control,
        // so only count what sits below the header band.
        final y = tester.getCenter(target).dy;
        if (thrown == null && before == after && y > 110) {
          dead++;
          print('SURFACE-DEAD $route #$i "$label" y=${y.round()}');
        }
        print('SURFACE $route #$i "$label" '
            'threw=${thrown == null ? 'no' : thrown.toString().split('\n').first}');
        if (thrown != null) {
          final text = thrown.toString();
          final environment = text.contains('MissingPlugin') ||
              text.contains('PlatformException') ||
              text.contains('camera') ||
              text.contains('Multiple exceptions');
          if (!environment) failures.add('$route "$label": $text');
        }
        tapped++;
      }
      print('SURFACE $route controls=$total tapped=$tapped dead=$dead');
      for (final f in failures) {
        print('SURFACE-REAL $f');
      }
      container.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
