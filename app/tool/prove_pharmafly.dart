import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/barcode_fit.dart';
import 'package:pharmacy_app/data/label_png.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';
import 'package:pharmacy_app/data/label_tspl.dart';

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
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('his template, laid out in dots', () async {
    final template = LabelTemplate.shipped;
    const values = LabelValues(
      pharmacy: 'صيدلية الزين الحديثة',
      itemName: 'LORATIN 10MG 20T',
      price: '10.00 جم',
      code: '6666660905',
      barcode: '6666660905',
      expiry: '11/2029',
    );
    final label = await renderLabel(template, values, drawBars: true);
    final fit = fitBarcode('6666660905',
        room: 216, quiet: 6, asked: BarcodeSymbology.itf);
    // ignore: avoid_print
    print('FLY label=${label.width}x${label.height} '
        'band=${label.barcodeLeft},${label.barcodeTop} '
        '${label.barcodeWidth}x${label.barcodeHeight}');
    // ignore: avoid_print
    print('FLY itf modules=${fit?.modules} module=${fit?.module} '
        'dots=${fit?.dots} symbology=${fit?.symbology.name}');
    final job = labelJob(
        label: label,
        code: '6666660905',
        template: template,
        barsInBitmap: true);
    final ascii = String.fromCharCodes(job.where((b) => b < 128));
    // ignore: avoid_print
    print('FLY size=${ascii.split('\r\n').take(2).join(' | ')}');
    File('/tmp/fly-label.png').writeAsBytesSync(await dotsToPng(label));

    // The same sticker for a 13-digit box code: Interleaved 2 of 5 needs an
    // even count, so it goes out with a leading zero if that is what fits.
    const ean = LabelValues(
      pharmacy: 'صيدلية الزين الحديثة',
      itemName: 'ABIMOL 500MG 20TAB',
      price: '87.50 جم',
      code: '6224000437435',
      barcode: '6224000437435',
      expiry: '06/2028',
    );
    final wide = await renderLabel(template, ean, drawBars: true);
    final wideFit = fitBarcode('6224000437435',
        room: 216, quiet: 6, asked: BarcodeSymbology.itf, minModule: 1);
    // ignore: avoid_print
    print('FLY ean modules=${wideFit?.modules} module=${wideFit?.module} '
        'dots=${wideFit?.dots}');
    File('/tmp/fly-ean.png').writeAsBytesSync(await dotsToPng(wide));
  });
}
