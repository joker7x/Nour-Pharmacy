import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/barcode_fit.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';

/// The sticker lays itself out the way his own label software does: the bar
/// takes its widest whole-dot width first and the words take what is left.
Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    arabic.addFont(Future.value(
        ByteData.view(File(file).readAsBytesSync().buffer)));
  }
  await arabic.load();
}

LabelValues values(String code) => LabelValues(
      pharmacy: 'صيدلية النور',
      itemName: 'AVETRIX 100GM GEL',
      price: '135.00',
      code: code,
      barcode: code,
      expiry: '09/2029',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('the bar keeps its own column between the turned edges', () async {
    final label =
        await renderLabel(LabelTemplate.shipped, values('6224000437435'),
            drawBars: true);
    // 304 dots less the two edges, the turned expiry and the turned price.
    expect(label.barcodeWidth, greaterThan(250));
    expect(label.barcodeWidth, lessThan(304));
    expect(label.barcodeHeight, greaterThanOrEqualTo(34));
  });

  test('the three code shapes fit the way the paper allows', () {
    BarcodeFit? fit(String code) =>
        fitBarcode(code, room: 304, quiet: 7, asked: BarcodeSymbology.itf);
    expect(fit('6224000437435')!.dots, 190);
    expect(fit('6224000437435')!.module, 2);
    expect(fit('6666660905')!.dots, 198);
    // Thirteen digits that fail the EAN check digit go out in Code 128, exact.
    final bad = fitBarcode('6224000437436',
        room: 304, quiet: 7, asked: BarcodeSymbology.itf);
    expect(bad!.symbology, BarcodeSymbology.code128);
    expect(bad.value, '6224000437436');
  });

  test('the fit behind it agrees', () {
    // Module 3 for an EAN is 285 dots of bars plus 66 of white: 351 on a
    // 304-dot label. The fitter has to refuse it, not draw to the edge.
    final ean = fitBarcode('6224000437435',
        room: 304, quiet: 11, asked: BarcodeSymbology.itf);
    expect(ean?.symbology, BarcodeSymbology.ean13);
    expect(ean?.module, 2);
    expect(ean!.dots + 22 * ean.module, lessThanOrEqualTo(304));
  });

  test('the sticker is still one 38 x 12.5 label', () async {
    final label =
        await renderLabel(LabelTemplate.shipped, values('6224000437435'),
            drawBars: true);
    expect(label.width, 304);
    expect(label.height, 100);
  });
}
