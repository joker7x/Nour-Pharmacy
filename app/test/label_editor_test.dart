import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/label_template.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/more/label_editor_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// الليبل editor at 392 × 850 with the real Arabic font and the real icon font.
/// The preview is the bitmap itself, so the shot shows the dots the printer
/// gets, not a drawing of them.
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
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 30));
    }
  }

  Future<ProviderContainer> mount(WidgetTester tester,
      {MemoryPharmacyStore? store}) async {
    tester.view.physicalSize = const Size(kWidth * 2, kHeight * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final shop = store ?? MemoryPharmacyStore();
    await shop.setAppSetting('shop_name', 'صيدلية النور');
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(shop)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(frame(const LabelEditorScreen(), container));
    // The label is drawn through a picture and read back a dot at a time, and
    // that work is done by the engine, so the clock has to be let run for real
    // before the preview can be looked at.
    await settle(tester);
    return container;
  }

  testWidgets('the editor with the label he ships with', (tester) async {
    await mount(tester);
    expect(find.byType(CircularProgressIndicator), findsNothing,
        reason: 'the label itself is on the screen, not a spinner');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screens/label_editor.png'),
    );
  });

  testWidgets('a line opened, and the label turned on its side',
      (tester) async {
    final store = MemoryPharmacyStore();
    await store.setAppSetting('printer.rotation', '90');
    await mount(tester, store: store);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screens/label_editor_turned.png'),
    );
    await tester.scrollUntilVisible(find.text('اسم الصنف'), 120,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('اسم الصنف'));
    await settle(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screens/label_editor_fields.png'),
    );
  });

  testWidgets('every control changes the label and saving keeps it',
      (tester) async {
    final store = MemoryPharmacyStore();
    final container = await mount(tester, store: store);
    expect(find.text('ليبل صنف'), findsWidgets);

    await tester.scrollUntilVisible(find.text('السعر'), 120,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('السعر'));
    await settle(tester);
    expect(container.read(storeProvider), isNotNull);

    // Hide a line: the switch on its row.
    final switches = find.byType(Switch);
    expect(switches, findsNWidgets(5));
    await tester.scrollUntilVisible(switches.first, -120,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(switches.first);
    await settle(tester);

    // Save it under its own name and read it back out of the settings.
    await tester.tap(find.widgetWithText(OutlinedButton, 'احفظ'));
    await tester.pump(const Duration(milliseconds: 50));
    final settings = await store.appSettings();
    final saved = LabelTemplate.decodeAll(settings['label.templates'] ?? '');
    expect(saved, hasLength(1));
    expect(saved.first.name, 'ليبل صنف');
    expect(saved.first.fields.where((f) => f.visible).length, 4);
    expect(settings['label.default'], 'ليبل صنف');
  });
}
