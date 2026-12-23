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
    arabic.addFont(Future.value(
        ByteData.view(File(file).readAsBytesSync().buffer)));
  }
  await arabic.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('the name he set now, on the sticker', () async {
    const values = LabelValues(
      pharmacy: 'صيدلية الزين الجديدة',
      itemName: 'AVETRIX 100GM GEL',
      price: '135.00',
      code: '6224000437435',
      barcode: '6224000437435',
      expiry: '09/2029',
    );
    final label = await renderLabel(LabelTemplate.shipped, values,
        drawBars: true);
    // ignore: avoid_print
    print('ZAIN band=${label.barcodeLeft},${label.barcodeTop} '
        '${label.barcodeWidth}x${label.barcodeHeight}');
    File('/tmp/zain.png').writeAsBytesSync(await dotsToPng(label));
  });
}
