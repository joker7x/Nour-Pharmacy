import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/more/settings_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// الإعدادات, the whole page, with the real fonts: what it looks like on his
/// phone and what the whole page holds.
const double kWidth = 392;

Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    arabic.addFont(
        Future.value(ByteData.view(File(file).readAsBytesSync().buffer)));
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

Widget frame(Widget child, ProviderContainer container) =>
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(kPalette),
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Directionality(textDirection: TextDirection.rtl, child: child),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadFonts();
    Directory('screens').createSync(recursive: true);
  });

  setUp(() {
    // The page asks the phone where its backups are; the test answers with an
    // empty folder, which is the honest answer for a shop with no copies yet.
    final dir = Directory.systemTemp.createTempSync('settings-shot');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => dir.path,
    );
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 30));
    }
  }

  Future<MemoryPharmacyStore> shop() async {
    final store = MemoryPharmacyStore();
    await store.setAppSetting('shop_name', 'صيدلية الزين الحديثة');
    await store.setAppSetting('shop_phone', '0102 345 6789');
    await store.setAppSetting('paper.width', '80');
    await store.setAppSetting('stock.low_default', '10');
    await store.setAppSetting('sale.default_discount', '0');
    await store.setAppSetting('money.rounding', '0');
    return store;
  }

  final prefix = Platform.environment['SHOT_NAME'] ?? 'settings';

  for (final shot in [('phone', 850.0), ('full', 1750.0)]) {
    testWidgets('الإعدادات: ${shot.$1}', (tester) async {
      tester.view.physicalSize = Size(kWidth * 2, shot.$2 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final store = await shop();
      final container = ProviderContainer(
        overrides: [storeProvider.overrideWithValue(store)],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(frame(const SettingsScreen(), container));
      await settle(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('screens/${prefix}_${shot.$1}.png'),
      );
    });
  }
}
