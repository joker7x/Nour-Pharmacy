import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('what a fresh install prints', () async {
    // The exact template the print button picks when nothing is saved.
    final template = LabelPrinter.templateFor(const {});
    const values = LabelValues(
      pharmacy: 'صيدلية النور',
      itemName: 'CEFOTAX 1G EPICO',
      price: '87.50 جم',
      code: '6224000437435',
      barcode: '6224000437435',
    );
    final label = await renderLabel(template, values, drawBars: true);
    final job = labelJob(
        label: label,
        code: '6224000437435',
        template: template,
        barsInBitmap: true);
    final ascii = latin1.decode(job.where((b) => b < 128).toList());
    // ignore: avoid_print
    print('RUNTIME template=${template.name} '
        '${template.widthMm}x${template.heightMm} gap=${template.gapMm}');
    // ignore: avoid_print
    print('RUNTIME label=${label.width}x${label.height} '
        'head=${ascii.split('\r\n').take(6).join(' | ')}');
    // ignore: avoid_print
    print('RUNTIME tail=${ascii.split('\r\n').where((l) => l.startsWith('BITMAP') || l.startsWith('PRINT') || l.startsWith('BARCODE')).join(' | ')}');
    // ignore: avoid_print
    print('RUNTIME bytes=${job.length}');
  });
}
