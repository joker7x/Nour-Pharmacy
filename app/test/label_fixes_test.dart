import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/label_printer.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';
import 'package:pharmacy_app/data/label_tspl.dart';

/// Three defects he photographed on 0.9.31: the name in the preview never
/// reached the paper, one label printed two stickers, and the item name was
/// cut by the sticker's bottom edge.
Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    final bytes = File(file).readAsBytesSync();
    arabic.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await arabic.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  final item = Item(
    id: 1,
    itemCode: '7000000000011',
    name: 'CENTRAVITA GINKO 20 CAP',
    nameAr: 'سنترفيتا جينكو 20',
    parts: 1,
    salesPrice: Money.parse('250.00'),
    costPrice: Money.parse('180.00'),
    stockPacks: 4,
    minStockAlert: 2,
    expiryDate: '2029-09-30',
    barcodes: const ['7000000000011'],
  );

  test('the name on the screen is the name on the paper', () {
    // Nothing saved yet: he typed it and pressed print.
    final typed = labelValuesFor(item, const {}, pharmacy: 'Basma rateb');
    print('FIX name typed="${typed.pharmacy}"');
    expect(typed.pharmacy, 'Basma rateb');

    // Saved: the stored setting is used when the screen passes nothing.
    final stored = labelValuesFor(item, {'label.pharmacy': 'Basma rateb'});
    print('FIX name stored="${stored.pharmacy}"');
    expect(stored.pharmacy, 'Basma rateb');

    // A sample name never reaches paper, however it arrives.
    final sample = labelValuesFor(item, const {}, pharmacy: 'صيدلية الزين الحديثة');
    print('FIX name sample="${sample.pharmacy}"');
    expect(sample.pharmacy, isEmpty);
  });

  test('one label fills one cell of a two-up page', () async {
    final template = LabelTemplate.shipped;
    final label = await renderLabel(
      template,
      const LabelValues(
        pharmacy: 'Basma rateb',
        itemName: 'CENTRAVITA GINKO 20 CAP',
        price: '250.00 جم',
        code: '7000000000011',
        barcode: '7000000000011',
      ),
    );
    final one = labelPageJob(
      sticker: label,
      template: template,
      pages: 1,
      pageWidthMm: 38,
      pageHeightMm: 25,
      cellDots: 100,
      leftDots: 0,
      cells: 1,
    );
    final two = labelPageJob(
      sticker: label,
      template: template,
      pages: 1,
      pageWidthMm: 38,
      pageHeightMm: 25,
      cellDots: 100,
      leftDots: 0,
      cells: 2,
    );
    String text(List<int> bytes) => utf8.decode(bytes, allowMalformed: true);
    print('FIX cells one=${'BITMAP'.allMatches(text(one)).length} '
        'two=${'BITMAP'.allMatches(text(two)).length}');
    expect('BITMAP'.allMatches(text(one)).length, 1);
    expect('BITMAP'.allMatches(text(two)).length, 2);
  });

  test('the item name is inside the sticker, not cut by its edge', () async {
    final template = LabelTemplate.shipped;
    final label = await renderLabel(
      template,
      const LabelValues(
        pharmacy: 'Basma rateb',
        itemName: 'CENTRAVITA GINKO 20 CAP EXTRA LONG NAME THAT WILL NOT FIT',
        price: '250.00 جم',
        code: '7000000000011',
        barcode: '7000000000011',
      ),
    );
    // The bottom row of the sticker: a name that runs past the edge leaves
    // black pixels on it.
    final lastRow = label.rows.sublist(
        (label.height - 1) * label.rowBytes, label.height * label.rowBytes);
    final dark = lastRow.where((b) => b != 0).length;
    print('FIX last row dark bytes=$dark of ${lastRow.length}');
    expect(dark, 0, reason: 'nothing is printed on the sticker edge');
  });
}
