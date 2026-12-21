import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_bitmap.dart';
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

const values = LabelValues(
  pharmacy: 'صيدلية النور',
  itemName: 'ABIMOL 500MG 20TAB',
  price: '87.50 جم',
  code: '6224000437435',
  barcode: '6224000437435',
  expiry: '06/2028',
);

/// How much ink is inside the bar band of the label as it will be sent.
int bandInk(LabelBitmap label) {
  var ink = 0;
  for (var y = label.barcodeTop;
      y < label.barcodeTop + label.barcodeHeight;
      y++) {
    for (var x = label.barcodeLeft;
        x < label.barcodeLeft + label.barcodeWidth;
        x++) {
      if (label.rows[y * label.rowBytes + (x >> 3)] & (0x80 >> (x & 7)) != 0) {
        ink++;
      }
    }
  }
  return ink;
}

void report(String tag, LabelBitmap label, List<int> job) {
  final ascii = latin1.decode(job.where((b) => b < 128).toList());
  final head = ascii
      .split('\r\n')
      .takeWhile((l) => !l.startsWith('BITMAP'))
      .toList();
  final tail = ascii
      .split('\r\n')
      .skipWhile((l) => !l.startsWith('BITMAP'))
      .toList();
  // ignore: avoid_print
  print('JOB $tag bytes=${job.length} bitmap=${label.width}x${label.height} '
      'rowBytes=${label.rowBytes} band=${label.barcodeLeft},${label.barcodeTop} '
      '${label.barcodeWidth}x${label.barcodeHeight} bandInk=${bandInk(label)}');
  // ignore: avoid_print
  print('JOB $tag head=${head.join(' | ')}');
  // ignore: avoid_print
  print('JOB $tag tail=${tail.first} ... ${tail.skip(1).join(' | ')}');
  // ignore: avoid_print
  print('JOB $tag hasBarcodeCommand=${ascii.contains('BARCODE')}');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('what the printer is sent', () async {
    const template = LabelTemplate.ringzRoll;
    final plain = await renderLabel(template, values);
    report('printer-now', plain,
        labelJob(label: plain, code: '6224000437435', template: template));

    final drawn = await renderLabel(template, values, drawBars: true);
    report(
        'bitmap-only',
        drawn,
        labelJob(
            label: drawn,
            code: '6224000437435',
            template: template,
            barsInBitmap: true));
  });
}
