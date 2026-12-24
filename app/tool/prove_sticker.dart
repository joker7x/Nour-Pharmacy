import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_bitmap.dart';
import 'package:pharmacy_app/data/label_png.dart';
import 'package:pharmacy_app/data/label_printer.dart';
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

int inkIn(LabelBitmap label, int top, int high) {
  var ink = 0;
  for (var y = top; y < top + high && y < label.height; y++) {
    for (var x = 0; x < label.width; x++) {
      if (label.rows[y * label.rowBytes + (x >> 3)] & (0x80 >> (x & 7)) != 0) {
        ink++;
      }
    }
  }
  return ink;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('two different stickers on one page, and one sticker alone', () async {
    final template = LabelPrinter.templateFor(const {});
    const a = LabelValues(
      pharmacy: 'صيدلية الزين الحديثة',
      itemName: 'ABIMOL 500MG 20TAB',
      price: '87.50 جم',
      code: '6224000437435',
      barcode: '6224000437435',
      expiry: '06/2028',
    );
    const b = LabelValues(
      pharmacy: 'صيدلية الزين الحديثة',
      itemName: 'BRONCHOPHANE 125ML SYP',
      price: '42.00 جم',
      code: '6224008407430',
      barcode: '6224008407430',
      expiry: '11/2027',
    );
    final page = await renderPage(template, [a, b], drawBars: true);
    final job = labelJob(
        label: page,
        code: a.code,
        template: template,
        barsInBitmap: true);
    final ascii = latin1.decode(job.where((b) => b < 128).toList());
    // ignore: avoid_print
    print('STICKER page=${page.width}x${page.height} '
        'head=${ascii.split('\r\n').take(6).join(' | ')}');
    // ignore: avoid_print
    print('STICKER tail=${ascii.split('\r\n').where((l) => l.startsWith('BITMAP') || l.startsWith('PRINT')).map((l) => l.startsWith('BITMAP') ? 'BITMAP 0,0,${page.rowBytes},${page.height},0,<${page.rows.length} bytes>' : l).join(' | ')}');
    // ignore: avoid_print
    print('STICKER ink top=${inkIn(page, 0, 100)} bottom=${inkIn(page, 100, 100)}');
    File('/tmp/sticker-page.png').writeAsBytesSync(await dotsToPng(page));

    final single = await renderPage(template, [a], drawBars: true);
    // ignore: avoid_print
    print('STICKER single ink top=${inkIn(single, 0, 100)} '
        'bottom=${inkIn(single, 100, 100)}');
    File('/tmp/sticker-single.png').writeAsBytesSync(await dotsToPng(single));
  });
}
