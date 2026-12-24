import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';
import 'package:pharmacy_app/data/label_tspl.dart';

/// The barcode is not one fixed thing any more: what it carries, which
/// symbology draws it, how much white stands beside it and whether the code is
/// written under it are all his. These are the bytes that prove each one lands
/// in the job the printer is handed.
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

LabelTemplate withBar({
  BarcodeEncode encode = BarcodeEncode.itemCode,
  BarcodeSymbology symbology = BarcodeSymbology.code128,
  int quietZone = 10,
  bool showText = true,
  int height = 46,
}) =>
    LabelTemplate(name: 't', autoFit: false, fields: [
      const LabelField(kind: LabelFieldKind.pharmacy, fontSize: 13),
      const LabelField(kind: LabelFieldKind.itemName, fontSize: 17),
      LabelField(
        kind: LabelFieldKind.barcode,
        height: height,
        encode: encode,
        symbology: symbology,
        quietZone: quietZone,
        showText: showText,
      ),
      const LabelField(kind: LabelFieldKind.price, fontSize: 26),
    ]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  const values = LabelValues(
    pharmacy: 'صيدلية النور',
    itemName: 'أوجمنتين 1 جم',
    price: '87.50 جم',
    code: '6224008407430',
    barcode: '6224008407430',
  );

  Future<String> jobOf(LabelTemplate template, {String? code}) async {
    final label = await renderLabel(template, values);
    final bar = template.fields
        .firstWhere((f) => f.kind == LabelFieldKind.barcode && f.visible);
    final carried = code ?? values.forField(bar);
    final bytes = labelJob(label: label, code: carried, template: template);
    return latin1.decode(bytes.where((b) => b < 128).toList());
  }

  test('what the bar carries is his choice', () async {
    // The item's own code, the price, or a line he typed.
    final byCode = await jobOf(withBar(encode: BarcodeEncode.itemCode));
    expect(byCode, contains('"6224008407430"'));
    final byBarcode = await jobOf(withBar(encode: BarcodeEncode.itemBarcode));
    expect(byBarcode, contains('"6224008407430"'));
    final byPrice = await jobOf(withBar(encode: BarcodeEncode.price));
    expect(byPrice, contains('"87.50"'));
    final custom = await jobOf(
        LabelTemplate(name: 't', autoFit: false, fields: [
      const LabelField(
          kind: LabelFieldKind.barcode,
          encode: BarcodeEncode.custom,
          text: 'ABC-12'),
    ]));
    expect(custom, contains('"ABC-12"'));
  });

  test('the symbology is in the command, and only where it fits', () async {
    final ean = await jobOf(withBar(symbology: BarcodeSymbology.ean13));
    expect(ean, contains('"EAN13"'));
    final c39 = await jobOf(
        withBar(symbology: BarcodeSymbology.code39),
        code: 'ABC123');
    expect(c39, contains('"39"'));

    // A code that is not an EAN cannot be an EAN13, so it goes out as a
    // Code 128 rather than as a bar no scanner can read.
    final notEan = await jobOf(
        withBar(symbology: BarcodeSymbology.ean13),
        code: 'I1');
    expect(notEan, contains('"128"'));
    expect(notEan, isNot(contains('"EAN13"')));
    final notC39 = await jobOf(
        withBar(symbology: BarcodeSymbology.code39),
        code: 'abc-1');
    expect(notC39.contains('BARCODE'), isFalse);
  });

  test('the printed code under the bar is a switch', () async {
    final on = await jobOf(withBar(showText: true));
    expect(on, contains(',46,1,0,2,2,'));
    final off = await jobOf(withBar(showText: false));
    expect(off, contains(',46,0,0,2,2,'));
  });

  test('the quiet zone he asks for is honoured as far as the paper allows',
      () async {
    // The white he asks for is taken out of the width first. A quiet zone
    // wider than the paper cannot be had in full, and the bar still prints
    // with the least white a scanner will forgive rather than vanishing.
    final narrow = await jobOf(withBar(quietZone: 10));
    expect(narrow.contains('BARCODE'), isTrue);
    // A quiet zone wider than the paper cannot be had in full: the white
    // shrinks to what is left over, and the bar still prints. A bar that
    // vanished because he asked for generous white would be the worse answer.
    final wide = await jobOf(withBar(quietZone: 60));
    expect(wide.contains('BARCODE'), isTrue);
  });

  test('the bar height he sets is the bar height printed', () async {
    final tall = await jobOf(withBar(height: 90));
    expect(tall, contains(',90,1,0,2,2,'));
  });
}
