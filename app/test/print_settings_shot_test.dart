import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/label_design.dart';
import 'package:pharmacy_app/data/label_template.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/more/label_setup_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// The merged page, the whole of it, at 392 wide with the real fonts: the
/// sticker, the paper, the item, then the printer and the receipt's bar.
const String hisDesign =
    'x:=:3.8:=:1.25:=:0.01:=:0.15:=:0:=:0:=:1:=:2:=:4.1:=:2.8:=:1\r\n'
    '3:=:3.2:=:0.99:=:0:=:Arial Narrow:=:10:=:True:=:91:=:10\r\n'
    '5:=:0.4:=:0.9:=:0:=:Arial Narrow:=:6:=:True:=:90:=:11-09\r\n'
    '2:=:0:=:0.04:=:1:=:MS PGothic:=:8:=:True:=:0:=:zain pharmacy\r\n'
    '1:=:0.5:=:0.355:=:1:=:I2of5PF2:=:12:=:False:=:0:=:6666660905\r\n'
    '0:=:0:=:1:=:1:=:Arabic Transparent:=:5.8:=:True:=:0:=:LORATIN 10MG 20T\r\n';

const double kWidth = 392;

Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    final bytes = File(file).readAsBytesSync();
    arabic.addFont(Future.value(ByteData.view(bytes.buffer)));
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

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 30));
    }
  }

  Future<MemoryPharmacyStore> shop() async {
    final store = MemoryPharmacyStore();
    await store.setAppSetting('shop_name', 'صيدلية النور');
    final design = LabelDesign.parse(hisDesign)!;
    final template = LabelTemplate(
      name: design.name,
      widthMm: design.widthMm,
      heightMm: design.heightMm,
      gapMm: design.derivedGapMm,
      perPage: 1,
      autoFit: false,
      design: design,
      fields: design.asFields(),
    );
    await store.setAppSetting('label.templates', LabelTemplate.encodeAll([template]));
    await store.setAppSetting('label.default', template.name);
    await store.upsertItem(Item(
      id: 1,
      itemCode: '100001',
      name: 'أوجمنتين 1 جم',
      parts: 10,
      salesPrice: Money.parse('87.50'),
      costPrice: Money.parse('62.00'),
      stockPacks: 24,
      minStockAlert: 10,
      expiryDate: '2027-09-30',
    ));
    return store;
  }

  for (final shot in const [
    ('print_settings_phone', 850.0),
    ('print_settings_full', 1700.0),
  ]) {
    testWidgets('merged page: ${shot.$1}', (tester) async {
      tester.view.physicalSize = Size(kWidth * 2, shot.$2 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final store = await shop();
      final container = ProviderContainer(
        overrides: [storeProvider.overrideWithValue(store)],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(frame(const LabelSetupScreen(), container));
      await settle(tester);

      // Pick the one item on the shelf, so the page shows a real name, a real
      // price and a real expiry rather than the place values.
      await tester.tap(find.textContaining('اختار صنف').first);
      await settle(tester);
      await tester.enterText(find.byType(TextField).last, 'أوجمنتين');
      await settle(tester);
      final row = find.text('أوجمنتين 1 جم');
      if (row.evaluate().isNotEmpty) {
        await tester.tap(row.last);
        await tester.pumpAndSettle();
        await settle(tester);
      } else {
        // ignore: avoid_print
        print('SHOT: item row not found');
      }

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('screens/${shot.$1}.png'),
      );
    });
  }
}
