import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_png.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';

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
}

const values = LabelValues(
  pharmacy: 'صيدلية النور',
  itemName: 'أوجمنتين 1 جم',
  price: '87.50 جم',
  code: '6224008407430',
  expiry: '06/2028',
  batch: 'B1234',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('the 38 x 12.5 roll label', () async {
    final template = LabelTemplate.ringzRoll;
    final fitted = template.autoFitLayout();
    final label = await renderLabel(template, values, drawBars: true);
    File('/tmp/roll-38x12.5.png')
        .writeAsBytesSync(await dotsToPng(label));
    // ignore: avoid_print
    print('ROLL fields=${fitted.fields.where((f) => f.visible).map((f) => '${f.kind.name}:${f.fontSize.toStringAsFixed(1)}').join(',')} '
        'bar=${label.barcodeHeight} top=${label.barcodeTop} '
        'size=${label.width}x${label.height}');
  });
}
