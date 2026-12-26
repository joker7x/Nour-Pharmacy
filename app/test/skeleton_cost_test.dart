import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/features/boot/home_skeleton.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    arabic.addFont(
        Future.value(ByteData.view(File(file).readAsBytesSync().buffer)));
  }
  await arabic.load();
}

/// What the first frame costs: the same launch with an empty box instead of
/// the skeleton, and with it, built the same number of times.
void main() {
  setUpAll(loadFonts);

  testWidgets('what the skeleton adds to the first frame', (tester) async {
    tester.view.physicalSize = const Size(393 * 3, 850 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    Future<double> cost(Widget child, {required bool warm}) async {
      final times = <int>[];
      for (var i = 0; i < 5; i++) {
        final watch = Stopwatch()..start();
        await tester.pumpWidget(MaterialApp(
          theme: buildTheme(kPalette),
          home: Directionality(textDirection: TextDirection.rtl, child: child),
        ));
        await tester.pump();
        times.add(watch.elapsedMicroseconds);
      }
      times.sort();
      return times[2] / 1000;
    }

    final empty = await cost(const SizedBox.expand(), warm: true);
    final skeleton = await cost(
        const HomeSkeleton(
          shop: 'بسمة راتب',
          date: 'السبت 26 ديسمبر',
          title: 'بنجهّز الأصناف',
          detail: '9,640 من 14,183 · من الفون',
          percent: 68,
        ),
        warm: true);
    print('EMPTY first frame: ${empty.toStringAsFixed(2)} ms');
    print('SKELETON first frame: ${skeleton.toStringAsFixed(2)} ms');
    print('ADDED: ${(skeleton - empty).toStringAsFixed(2)} ms');
  });
}
