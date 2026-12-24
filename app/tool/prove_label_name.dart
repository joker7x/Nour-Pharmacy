import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/label_png.dart';
import 'package:pharmacy_app/data/label_printer.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';

/// The sticker as it comes off the printer: 38 x 12.5 mm, whole, at the dots
/// the printer gets. Once with his shop name set, once with no name at all, so
/// the bottom line can be read before anyone trusts a printed sticker.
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

  test('the sticker with his name, and the sticker with none', () async {
    final item = Item(
      id: 1,
      itemCode: '6224000437435',
      name: 'أوجمنتين 1 جم',
      parts: 10,
      salesPrice: Money.parse('87.50'),
      costPrice: Money.parse('62.00'),
      stockPacks: 12,
      minStockAlert: 5,
      expiryDate: '2028-06-30',
      barcodes: const ['6224000437435'],
    );

    final named = labelValuesFor(item, {'shop_name': 'صيدلية النور'});
    final blank = labelValuesFor(item, const {});
    final template = LabelPrinter.templateFor({'shop_name': 'صيدلية النور'});

    // A name longer than the line: it must be cut, not shrunk to a smudge and
    // not spilled over the bar.
    final longName = labelValuesFor(
        item, {'shop_name': 'صيدلية النور فارما الحديثة للإمداد الدوائي'});

    for (final pair in [
      ('named', named),
      ('blank', blank),
      ('long', longName),
      ('huge', labelValuesFor(item, {
        'shop_name':
            'صيدلية النور فارما الحديثة للإمداد الدوائي والخدمات الطبية المتكاملة'
      })),
    ]) {
      final values = pair.$2;
      final label = await renderLabel(template, values, drawBars: true);
      final png = await dotsToPng(label);
      final path = '/tmp/label-${pair.$1}.png';
      File(path).writeAsBytesSync(png);
      // ignore: avoid_print
      print('LABEL ${pair.$1}: dots=${label.width}x${label.height} '
          'mm=${template.widthMm}x${template.heightMm} '
          'pharmacy="${values.pharmacy}" bytes=${png.length}');
    }
  });
}
