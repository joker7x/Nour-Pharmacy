import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/features/boot/home_skeleton.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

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
  // The icon font too, or every icon renders as an empty square and the
  // screenshot is useless as evidence.
  final root =
      Platform.environment['FLUTTER_ROOT'] ?? '/downloads/toolchain/flutter';
  final icons =
      File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(
        Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
    await loader.load();
  }
}

Future<void> shot(WidgetTester tester, Widget child, String path) async {
  tester.view.physicalSize = const Size(393 * 3, 850 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: buildTheme(kPalette),
    home: Directionality(textDirection: TextDirection.rtl, child: child),
  ));
  await tester.pump(const Duration(milliseconds: 60));
  await expectLater(
      find.byType(HomeSkeleton), matchesGoldenFile(path));
}

void main() {
  setUpAll(loadFonts);

  testWidgets('first frame', (tester) async {
    await shot(
        tester,
        const HomeSkeleton(
          shop: 'بسمة راتب',
          date: 'السبت 26 ديسمبر',
          title: 'بنجهّز الأصناف',
          detail: '9,640 من 14,183 · من الفون',
          percent: 68,
        ),
        'goldens/skeleton_first.png');
  });

  testWidgets('stopped', (tester) async {
    await shot(
        tester,
        HomeSkeleton(
          shop: 'بسمة راتب',
          date: 'السبت 26 ديسمبر',
          title: 'وقفنا عند الأصناف',
          detail: '',
          percent: 68,
          stopped: true,
          onRetry: () {},
        ),
        'goldens/skeleton_stopped.png');
  });
}
