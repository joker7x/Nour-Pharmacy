import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/barcode_fit.dart';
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

const avetrix = LabelValues(
  pharmacy: 'صيدلية النور',
  itemName: 'AVETRIX 100GM GEL',
  price: '135.00',
  code: '6224000437435',
  barcode: '6224000437435',
  expiry: '01/29',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('AVETRIX as the app prints it', () async {
    final template = LabelTemplate.shipped;
    final label = await renderLabel(template, avetrix, drawBars: true);
    final bar = template.fields.firstWhere((f) => f.kind == LabelFieldKind.barcode);
    final fit = fitBarcode('6224000437435',
        room: label.barcodeWidth,
        quiet: bar.quietZone,
        asked: bar.symbology,
        maxModule: template.narrow,
        minModule: 1);
    // ignore: avoid_print
    print('AVETRIX sym=${fit?.symbology.name} modules=${fit?.modules} '
        'module=${fit?.module} dots=${fit?.dots} '
        'barH=${label.barcodeHeight} band=${label.barcodeWidth}');
    File('/tmp/avetrix-before.png')
        .writeAsBytesSync(await dotsToPng(label));
  });
}
