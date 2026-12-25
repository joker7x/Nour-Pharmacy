import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

import '../design/frames_a.dart';
import '../design/frames_b.dart';
import '../design/frames_c.dart';
import '../design/frames_d.dart';
import '../design/frames_e.dart';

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
    final bytes = icons.readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

void main() {
  setUpAll(() async {
    await loadFonts();
    Directory('design').createSync(recursive: true);
  });

  Future<void> shoot(WidgetTester tester, String name, Widget body) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(kPalette),
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(backgroundColor: kPalette.app, body: body),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('design/$name.png'));
  }

  testWidgets('A1 cash as a sheet', (t) => shoot(t, 'A1-sheet', frameA1()));
  testWidgets('A2 cash inline', (t) => shoot(t, 'A2-inline', frameA2()));
  testWidgets('B1 drawer card', (t) => shoot(t, 'B1-drawer', frameB1()));
  testWidgets('B2 two columns', (t) => shoot(t, 'B2-columns', frameB2()));
  testWidgets('B3 statement', (t) => shoot(t, 'B3-statement', frameB3()));
  testWidgets('C1 before', (t) => shoot(t, 'C1-before', frameC1()));
  testWidgets('C2 during', (t) => shoot(t, 'C2-during', frameC2()));
  testWidgets('C3 after', (t) => shoot(t, 'C3-after', frameC3()));
  testWidgets('C4 empty', (t) => shoot(t, 'C4-empty', frameC4()));
  testWidgets('D1 reel', (t) => shoot(t, 'D1-reel', frameD1()));
  testWidgets('D2 mid swipe', (t) => shoot(t, 'D2-midswipe', frameD2()));
  testWidgets('E1 state first', (t) => shoot(t, 'E1-state', frameE1()));
  testWidgets('E2 search first', (t) => shoot(t, 'E2-search', frameE2()));
  testWidgets('E3 table', (t) => shoot(t, 'E3-table', frameE3()));
}
