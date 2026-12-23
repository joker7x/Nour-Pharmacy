import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/label_template.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/more/label_setup_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// The one screen that changes the sticker for every item, at 392 × 850 with
/// the real fonts, showing the bitmap the printer would get.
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

  testWidgets('the sticker screen: four numbers and one save', (tester) async {
    tester.view.physicalSize = const Size(kWidth * 2, kHeight * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final shop = MemoryPharmacyStore();
    await shop.setAppSetting('shop_name', 'صيدلية النور');
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(shop)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(frame(const LabelSetupScreen(), container));
    await settle(tester);

    expect(find.byType(CircularProgressIndicator), findsNothing);
    // Five numbers, the paper and the printer: nothing else on the page.
    expect(find.text('عرض الليبل'), findsOneWidget);
    expect(find.text('طول الليبل'), findsOneWidget);
    expect(find.text('الفراغ بين الليبلين'), findsOneWidget);
    expect(find.text('السواد'), findsOneWidget);
    expect(find.text('السرعة'), findsOneWidget);
    // Two taps: a sticker out of the printer, and his own design file in.
    expect(find.text('اطبع ليبل تجربة'), findsOneWidget);
    expect(find.text('استيراد قالب'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screens/label_setup.png'));

    // There is no save button: changing a number writes the template every
    // print reads.
    await tester.tap(find.byIcon(Icons.add).first);
    await settle(tester);
    final settings = await shop.appSettings();
    final saved = LabelTemplate.decodeAll(settings['label.templates'] ?? '');
    expect(saved, hasLength(1));
    expect(saved.first.heightMm, 12.5);
    expect(saved.first.perPage, 1);
    expect(settings['label.default'], saved.first.name);
  });
}
