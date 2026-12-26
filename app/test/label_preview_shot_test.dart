import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_png.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';

/// What the settings screen actually draws, at the size it draws it.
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

void main() {
  setUpAll(loadFonts);
  test('draw the shipped label', () async {
    final template = LabelTemplate.shipped;
    final bitmap = await renderPage(template, const [
      LabelValues(
        pharmacy: 'Basma rateb',
        itemName: 'ADOL 500MG 24TAB',
        price: '135.00 جم',
        code: '6291100080069',
        barcode: '6291100080069',
        expiry: '09/2029',
      ),
    ], drawBars: true);
    final png = await dotsToPng(bitmap);
    File('/tmp/label-shipped.png').writeAsBytesSync(png);
    print('wrote /tmp/label-shipped.png ${png.length} bytes');

    final ringz = LabelTemplate.ringzRoll;
    final page = await renderPage(ringz, const [
      LabelValues(
        pharmacy: 'Basma rateb',
        itemName: 'ADOL 500MG 24TAB',
        price: '135.00 جم',
        code: '6291100080069',
        barcode: '6291100080069',
        expiry: '09/2029',
      ),
    ], drawBars: true);
    final pagePng = await dotsToPng(page);
    File('/tmp/label-ringz.png').writeAsBytesSync(pagePng);
    print('wrote /tmp/label-ringz.png ${pagePng.length} bytes');
  });
}
