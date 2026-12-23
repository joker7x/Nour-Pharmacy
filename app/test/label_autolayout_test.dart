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

  test('the band is the whole 38 mm less two dots each side', () async {
    final label =
        await renderLabel(LabelTemplate.shipped, values('6224000437435'),
            drawBars: true);
    expect(label.barcodeWidth, 300);
    expect(label.barcodeHeight, greaterThanOrEqualTo(34));
  });

  test('the three code shapes fit the way the paper allows', () {
    BarcodeFit? fit(String code) =>
        fitBarcode(code, room: 300, quiet: 6, asked: BarcodeSymbology.itf);
    expect(fit('6224000437435')!.dots, 285);
    expect(fit('6666660905')!.dots, 198);
    expect(fit('06224000437436')!.dots, 270);
  });

  test('the fit behind it agrees', () {
    final ean = fitBarcode('6224000437435',
        room: 300, quiet: 6, asked: BarcodeSymbology.itf);
    expect(ean?.symbology, BarcodeSymbology.ean13);
    expect(ean?.module, 3);
    final padded = fitBarcode('06224000437436',
        room: 300, quiet: 6, asked: BarcodeSymbology.itf);
    expect(padded?.symbology, BarcodeSymbology.itf);
    expect(padded?.module, 2);
  });

  test('the sticker is still one 38 x 12.5 label', () async {
    final label =
        await renderLabel(LabelTemplate.shipped, values('6224000437435'),
            drawBars: true);
    expect(label.width, 304);
    expect(label.height, 100);
  });
}
