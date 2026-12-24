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

  test('one tap prints one 38 x 25 page carrying two stickers', () async {
    final template = LabelPrinter.templateFor(const {});
    const values = LabelValues(
      pharmacy: 'صيدلية النور',
      itemName: 'NESTLE NAN OPTIPRO 1 400GM',
      price: '87.50 جم',
      code: '7613034977270',
      barcode: '7613034977270',
    );
    final page = await renderPage(template, [values], drawBars: true);
    final job = labelJob(
        label: page,
        code: '7613034977270',
        template: template,
        barsInBitmap: true);
    final ascii = latin1.decode(job.where((b) => b < 128).toList());
    // ignore: avoid_print
    print('PAGE template=${template.widthMm}x${template.heightMm} '
        'perPage=${template.perPage} page=${template.pageHeightMm}mm');
    // ignore: avoid_print
    print('PAGE bitmap=${page.width}x${page.height} '
        'head=${ascii.split('\r\n').take(6).join(' | ')}');
    // ignore: avoid_print
    print('PAGE tail=${ascii.split('\r\n').where((l) => l.startsWith('BITMAP') || l.startsWith('PRINT') || l.startsWith('BARCODE')).map((l) => l.startsWith('BITMAP') ? 'BITMAP 0,0,${page.rowBytes},${page.height},0,<${page.rows.length} bytes>' : l).join(' | ')}');
    // ignore: avoid_print
    print('PAGE ink top=${inkIn(page, 0, 100)} bottom=${inkIn(page, 100, 100)} '
        'bytes=${job.length}');
    File('/tmp/page-38x25.png').writeAsBytesSync(await dotsToPng(page));
  });
}
