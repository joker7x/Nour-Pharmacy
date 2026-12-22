import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_bitmap.dart';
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

const values = LabelValues(
  pharmacy: 'صيدلية الزين الحديثة',
  itemName: 'NESTLE NAN OPTIPRO 1 400GM',
  price: '87.50 جم',
  code: '7613034977270',
  barcode: '7613034977270',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('one tap feeds one 38 x 25 page with two stickers on it', () async {
    final template = LabelPrinter.templateFor(const {});
    expect(template.heightMm, 12.5);
    expect(template.perPage, 2);
    expect(template.pageHeightMm, 25);

    final page = await renderPage(template, [values], drawBars: true);
    expect(page.width, 304);
    expect(page.height, 200);

    final job = labelJob(
        label: page,
        code: values.code,
        template: template,
        barsInBitmap: true);
    final ascii = latin1.decode(job.where((b) => b < 128).toList());
    expect(ascii, contains('SIZE 304 dot, 200 dot\r\n'));
    expect(ascii, contains('GAP 0 mm, 0 mm\r\n'));
    expect(ascii, contains('BITMAP 0,0,38,200,0,'));
    expect(ascii, contains('PRINT 1,1\r\n'));
    expect(ascii, isNot(contains('BARCODE')));
    expect(ascii, isNot(contains('TEXT')));

    // One item fills the top half and leaves the second half empty: repeating
    // the same item wastes a label.
    expect(inkIn(page, 0, 100), greaterThan(1000));
    expect(inkIn(page, 100, 100), 0);

    // Two items fill the page, one sticker each, in the order they were given.
    const second = LabelValues(
      pharmacy: 'صيدلية الزين الحديثة',
      itemName: 'BRONCHOPHANE 125ML SYP',
      price: '42.00 جم',
      code: '6224008407430',
      barcode: '6224008407430',
      expiry: '11/2027',
    );
    final two = await renderPage(template, [values, second], drawBars: true);
    expect(inkIn(two, 0, 100), greaterThan(1000));
    expect(inkIn(two, 100, 100), greaterThan(1000));
    expect(two.height, 200);
  });

  test('an old 38 x 25 template is migrated on the way in', () {
    final legacy = jsonEncode([
      {
        'name': 'ليبل صنف',
        'widthMm': 38,
        'heightMm': 25,
        'gapMm': 2,
        'narrow': 2,
        'fields': const [],
      }
    ]);
    final migrated = LabelTemplate.decodeAll(legacy).single;
    expect(migrated.heightMm, 12.5, reason: 'the sticker, not the old page');
    expect(migrated.gapMm, 0);
    expect(migrated.perPage, 2);

    // A label of any other size is left exactly as he set it.
    final other = jsonEncode([
      {
        'name': 'كبير',
        'widthMm': 50,
        'heightMm': 30,
        'gapMm': 2,
        'fields': const [],
      }
    ]);
    final kept = LabelTemplate.decodeAll(other).single;
    expect(kept.heightMm, 30);
    expect(kept.perPage, 1);

    // And a saved page keeps its own page count.
    final saved = LabelTemplate.decodeAll(LabelTemplate.encodeAll([migrated]));
    expect(saved.single.perPage, 2);
    expect(saved.single.heightMm, 12.5);
  });
}
