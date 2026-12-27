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

/// The one screen that changes the sticker for every item, at 392 × 850 with
/// the real fonts, showing the bitmap the printer would get.
const String hisDesign =
    'x:=:3.8:=:1.25:=:0.01:=:0.15:=:0:=:0:=:1:=:2:=:4.1:=:2.8:=:1\r\n'
    '3:=:3.2:=:0.99:=:0:=:Arial Narrow:=:10:=:True:=:91:=:10\r\n'
    '5:=:0.4:=:0.9:=:0:=:Arial Narrow:=:6:=:True:=:90:=:11-09\r\n'
    '2:=:0:=:0.04:=:1:=:MS PGothic:=:8:=:True:=:0:=:zain pharmacy\r\n'
    '1:=:0.5:=:0.355:=:1:=:I2of5PF2:=:12:=:False:=:0:=:6666660905\r\n'
    '0:=:0:=:1:=:1:=:Arabic Transparent:=:5.8:=:True:=:0:=:LORATIN 10MG 20T\r\n';

const double kWidth = 392;
const double kHeight = 850;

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

  testWidgets('one page: the sticker under the finger, the paper, a real item',
      (tester) async {
    tester.view.physicalSize = const Size(kWidth * 2, kHeight * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final shop = MemoryPharmacyStore();
    await shop.setAppSetting('shop_name', 'صيدلية النور');
    // His own design, already imported: five elements with their own numbers.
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
    await shop.setAppSetting(
        'label.templates', LabelTemplate.encodeAll([template]));
    await shop.setAppSetting('label.default', template.name);
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(shop)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(frame(const LabelSetupScreen(), container));
    await settle(tester);

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('إعدادات الطباعة'), findsOneWidget);
    expect(find.text('عرض الليبل'), findsOneWidget);
    expect(find.text('طول الليبل'), findsOneWidget);
    expect(find.text('الفراغ بين الليبلين'), findsOneWidget);
    expect(find.text('السواد'), findsOneWidget);
    expect(find.text('السرعة'), findsOneWidget);
    // Nothing prints a sample any more: the button waits for a real item.
    expect(find.text('اختار صنف واطبع'), findsOneWidget);

    // Pick the price on the sticker: it sits in the right-hand column.
    final canvas = find.byType(AspectRatio).first;
    final box = tester.getRect(canvas);
    await tester.tapAt(
        Offset(box.left + box.width * 0.88, box.top + box.height * 0.5));
    await settle(tester);
    expect(find.text('السعر'), findsOneWidget);
    expect(find.text('10.0 نقطة'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screens/label_setup.png'));

    // Moving it writes the element's own numbers.
    final before = LabelTemplate.decodeAll(
            (await shop.appSettings())['label.templates'] ?? '')
        .first
        .design!
        .elementOf(LabelFieldKind.price)!;
    await tester.dragFrom(
        Offset(box.left + box.width * 0.88, box.top + box.height * 0.5),
        const Offset(0, 24));
    await settle(tester);
    final after = LabelTemplate.decodeAll(
            (await shop.appSettings())['label.templates'] ?? '')
        .first
        .design!
        .elementOf(LabelFieldKind.price)!;
    expect(after.yCm, isNot(before.yCm));
  });
}
