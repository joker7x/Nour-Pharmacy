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

LabelValues _v(String caption) => LabelValues(
      pharmacy: 'صيدلية الزين الحديثة',
      itemName: caption,
      price: '6666660905',
      code: '6666660905',
      barcode: '6666660905',
      expiry: '11/29',
    );

LabelTemplate _with(int height, BarcodeSymbology sym, {bool text = false}) =>
    LabelTemplate.shipped.copyWith(fields: [
      for (final f in LabelTemplate.shipped.fields)
        f.kind == LabelFieldKind.barcode
            ? f.copyWith(height: height, symbology: sym, showText: text)
            : f,
    ]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('the same code four ways', () async {
    final variants = <(String, LabelTemplate, String)>[
      ('A', _with(34, BarcodeSymbology.itf), 'A I2OF5 2DOT'),
      ('B', _with(48, BarcodeSymbology.itf), 'B I2OF5 2DOT TALL'),
      ('C', _with(34, BarcodeSymbology.code128), 'C CODE128 2DOT'),
      ('D', _with(48, BarcodeSymbology.code128), 'D CODE128 2DOT TALL'),
      ('E', _with(34, BarcodeSymbology.itf, text: true), 'E I2OF5 + DIGITS'),
    ];
    for (final (tag, template, caption) in variants) {
      final label = await renderLabel(template, _v(caption), drawBars: true);
      final bar = template.fields
          .firstWhere((f) => f.kind == LabelFieldKind.barcode);
      final fit = fitBarcode('6666660905',
          room: label.barcodeWidth,
          quiet: bar.quietZone,
          asked: bar.symbology,
          maxModule: template.narrow,
          minModule: 1);
      // ignore: avoid_print
      print('DIAG $tag ${fit?.symbology.name} modules=${fit?.modules} '
          'module=${fit?.module} dots=${fit?.dots} '
          'band=${label.barcodeLeft},${label.barcodeTop} '
          '${label.barcodeWidth}x${label.barcodeHeight}');
      File('/tmp/diag-$tag.png').writeAsBytesSync(await dotsToPng(label));
    }
  });
}
