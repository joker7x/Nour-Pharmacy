import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_bitmap.dart';
import 'package:pharmacy_app/data/label_design.dart';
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
  test('five stickers in one job', () async {
    await loadFonts();
    final design = LabelDesign.fromBytes(File('/tmp/his.fld').readAsBytesSync())!;
    final template = LabelTemplate(
      name: design.name,
      widthMm: design.widthMm,
      heightMm: design.heightMm,
      gapMm: 2,
      perPage: 1,
      autoFit: false,
      design: design,
      fields: design.asFields(),
    );
    final values = LabelValues(
      pharmacy: 'صيدلية الزين الحديثة',
      itemName: 'AVETRIX 100GM GEL',
      price: '135.00 جم',
      code: '6224000437435',
      barcode: '6224000437435',
      expiry: '09/2029',
    );
    final sticker = await renderLabel(template, values, drawBars: true);
    final job = labelJob(
        label: sticker,
        code: '6224000437435',
        template: template,
        barsInBitmap: true,
        copies: 5);
    final head = latin1.decode(job.take(220).toList());
    print('HEAD ${head.split('\r\n').take(8).join(' | ')}');
    final text = latin1.decode(job.where((b) => b < 128).toList());
    for (final line in text.split(RegExp(r'[\r\n]+'))) {
      if (line.startsWith('PRINT') ||
          line.startsWith('SIZE') ||
          line.startsWith('GAP') ||
          line.startsWith('BARCODE')) {
        print('LINE $line');
      }
    }
    print('HAS_BARCODE ${text.contains('BARCODE')}');

    // The strip the printer will feed: the same sticker every pitch, so each
    // copy's ink can be measured against its own band.
    final pitch = ((template.heightMm + template.gapMm) * 8).round();
    final rows = sticker.height;
    final strip = Uint8List(sticker.rowBytes * pitch * 5);
    for (var copy = 0; copy < 5; copy++) {
      for (var y = 0; y < rows; y++) {
        final from = y * sticker.rowBytes;
        final to = (copy * pitch + y) * sticker.rowBytes;
        strip.setRange(to, to + sticker.rowBytes,
            sticker.rows.sublist(from, from + sticker.rowBytes));
      }
    }
    print('PITCH $pitch dots = ${template.heightMm + template.gapMm} mm');
    for (var copy = 0; copy < 5; copy++) {
      var first = -1, last = -1;
      for (var y = 0; y < pitch; y++) {
        final at = (copy * pitch + y) * sticker.rowBytes;
        final band = strip.sublist(at, at + sticker.rowBytes);
        if (band.any((b) => b != 0)) {
          if (first < 0) first = y;
          last = y;
        }
      }
      print('STICKER ${copy + 1} ink rows $first..$last of 0..${pitch - 1} '
          '(sticker 0..${rows - 1}, gap ${rows}..${pitch - 1})');
    }
    final png = await dotsToPng(LabelBitmap(
        width: sticker.width,
        height: pitch * 5,
        rows: strip));
    File('/tmp/five-strip.png').writeAsBytesSync(png);
  });
}
