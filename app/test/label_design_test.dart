import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_bitmap.dart';
import 'package:pharmacy_app/data/label_design.dart';
import 'package:pharmacy_app/data/label_design_render.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';

/// His own design, exactly as his program writes it: five elements, no PHO,
/// no sixth number.
const String hisFile = 'x:=:3.8:=:1.25:=:0.01:=:0.15:=:0:=:0:=:1:=:2:=:4.1:=:2.8:=:1\r\n'
    '3:=:3.2:=:0.99:=:0:=:Arial Narrow:=:10:=:True:=:91:=:10\r\n'
    '5:=:0.4:=:0.9:=:0:=:Arial Narrow:=:6:=:True:=:90:=:11-09\r\n'
    '2:=:0:=:0.04:=:1:=:MS PGothic:=:8:=:True:=:0:=:zain pharmacy\r\n'
    '1:=:0.5:=:0.355:=:1:=:I2of5PF2:=:12:=:False:=:0:=:6666660905\r\n'
    '0:=:0:=:1:=:1:=:Arabic Transparent:=:5.8:=:True:=:0:=:LORATIN 10MG 20T\r\n';

/// One of the sheet designs from the same program: six across, twenty-four
/// down, on a 21 × 30 cm page, with the PHO mark and the phone line.
const String sheetFile =
    '144:=:3.49:=:1.232:=:0.09:=:0:=:0:=:0:=:6:=:24:=:21:=:30:=:1\r\n'
        '7:=:0:=:0.83:=:1:=:MCS FREEDOM:=:6.8:=:True:=:0:=:tel 55555555\r\n'
        '5:=:0.5:=:0.76:=:0:=:Arial Narrow:=:6:=:True:=:90:=:11-09\r\n'
        '6:=:0.35:=:0.76:=:0:=:Arial Narrow:=:4.5:=:True:=:90:=:882344\r\n'
        '2:=:0:=:0.03:=:1:=:MCS FREEDOM:=:7:=:True:=:0:=:zain pharmacy\r\n'
        '1:=:0:=:0.3:=:1:=:I2of5PF2:=:8.5:=:False:=:0:=:6666660905\r\n'
        '3:=:2.9:=:0.76:=:0:=:Arial Narrow:=:6:=:True:=:90:=:555.5 LE\r\n'
        '4:=:2.75:=:0.76:=:0:=:Arial Narrow:=:3.5:=:False:=:90:=:PHO\r\n'
        '0:=:0:=:0.75:=:1:=:Arabic Transparent:=:5.8:=:True:=:0:=:LORATIN 10MG 20T\r\n';

const LabelValues avetrix = LabelValues(
  pharmacy: 'صيدلية الزين الحديثة',
  itemName: 'AVETRIX 20MG 10TAB',
  price: '135.00 جم',
  code: '6224000437435',
  barcode: '6224000437435',
  expiry: '09/2029',
);

/// The label is measured with the app's own Arabic face: without it the test
/// measures a stand-in font and every number here would be about that font.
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

  test('his own file reads as the five elements it holds', () {
    final design = LabelDesign.parse(hisFile, fileName: 'الاساسي.fld')!;
    expect(design.widthCm, 3.8);
    expect(design.heightCm, 1.25);
    expect(design.topMarginCm, 0.01);
    expect(design.leftMarginCm, 0.15);
    expect(design.pageWidthCm, 4.1);
    expect(design.pageHeightCm, 2.8);
    expect(design.columns, 1);
    expect(design.rows, 2);
    expect(design.perPage, 2);
    expect(design.elements.length, 5);
    expect(design.elements.map((e) => e.kind).toList(), [
      LabelFieldKind.price,
      LabelFieldKind.expiry,
      LabelFieldKind.pharmacy,
      LabelFieldKind.barcode,
      LabelFieldKind.itemName,
    ]);
    final price = design.elementOf(LabelFieldKind.price)!;
    expect(price.xCm, 3.2);
    expect(price.yCm, 0.99);
    expect(price.sizePt, 10);
    expect(price.angle, 91);
    expect(price.turned, isTrue);
    final bar = design.elementOf(LabelFieldKind.barcode)!;
    expect(bar.symbology, BarcodeSymbology.itf);
    expect(bar.align, 1);
    expect(design.unknownTypes, isEmpty);
  });

  test('a sheet design keeps its grid, its page and its eight elements', () {
    final design = LabelDesign.parse(sheetFile)!;
    expect(design.columns, 6);
    expect(design.rows, 24);
    expect(design.perPage, 24);
    expect(design.pageWidthCm, 21);
    expect(design.pageHeightCm, 30);
    expect(design.elements.length, 8);
    // The two elements his own design does not use are read, not dropped.
    expect(design.elementOf(LabelFieldKind.code), isNotNull);
    expect(design.elements.where((e) => e.type == 4), hasLength(1));
    expect(design.elements.where((e) => e.type == 7), hasLength(1));
  });

  test('an element this build cannot draw is reported, not dropped', () {
    final design = LabelDesign.parse(
        'x:=:3.8:=:1.25:=:0:=:0:=:0:=:0:=:1:=:1:=:4.1:=:2.8:=:1\r\n'
        '9:=:0:=:0:=:0:=:Arial Narrow:=:6:=:True:=:0:=:what\r\n'
        '0:=:0:=:1:=:1:=:Arabic Transparent:=:5.8:=:True:=:0:=:name\r\n')!;
    expect(design.unknownTypes, [9]);
    expect(design.elements, hasLength(1));
  });

  test('a file that is not a design is refused rather than guessed', () {
    expect(LabelDesign.parse('hello'), isNull);
    expect(LabelDesign.parse(''), isNull);
    expect(LabelDesign.parse('a:=:b:=:c'), isNull);
  });

  test('the sticker is drawn at the size the file gives', () async {
    final design = LabelDesign.parse(hisFile)!;
    final label = await renderDesignLabel(design, avetrix);
    expect(label.width, 304);
    expect(label.height, 100);
  });

  test('the bar keeps clear white on both sides of the turned columns',
      () async {
    final design = LabelDesign.parse(hisFile)!;
    final label = await renderDesignLabel(design, avetrix);
    expect(label.hasBarcode, isTrue);
    // A 13-digit EAN at two dots a module: 95 modules.
    expect(label.barcodeWidth, 190);
    final expiry = design.elementOf(LabelFieldKind.expiry)!;
    final price = design.elementOf(LabelFieldKind.price)!;
    final expiryEdge = expiry.xCm * kDotsPerCm + 6 * kDotsPerPt / 2;
    final priceEdge = price.xCm * kDotsPerCm - 10 * kDotsPerPt / 2;
    expect(label.barcodeLeft - expiryEdge, greaterThanOrEqualTo(4));
    expect(priceEdge - (label.barcodeLeft + label.barcodeWidth),
        greaterThanOrEqualTo(4));
  });

  test('a page carries every sticker of its grid', () async {
    final design = LabelDesign.parse(sheetFile)!;
    final page = await renderDesignPage(design, const [avetrix]);
    expect(page.width, design.pageWidthDots);
    expect(page.height, design.pageHeightDots);
    expect(page.width, 1678);
    expect(page.height, 2398);
    // The first sticker on the sheet is drawn: its top rows carry ink.
    final top = page.rows.sublist(0, page.rowBytes * 30);
    expect(top.any((byte) => byte != 0), isTrue);
  });

  /// The rows and columns that carry ink inside a column band.
  (int, int, int, int) inkOf(LabelBitmap label,
      {int left = 0, int? right, int? until}) {
    final end = right ?? label.width - 1;
    final lastRow = until ?? label.height - 1;
    var minRow = 999, maxRow = -1, minCol = 999, maxCol = -1;
    for (var y = 0; y <= lastRow; y++) {
      for (var x = left; x <= end; x++) {
        final on =
            (label.rows[y * label.rowBytes + (x >> 3)] & (0x80 >> (x & 7))) != 0;
        if (!on) continue;
        if (y < minRow) minRow = y;
        if (y > maxRow) maxRow = y;
        if (x < minCol) minCol = x;
        if (x > maxCol) maxCol = x;
      }
    }
    return (minRow, maxRow, minCol, maxCol);
  }

  test('the price lands in the same rows whatever the item name is', () async {
    final design = LabelDesign.parse(hisFile)!;
    LabelValues withName(String name) => LabelValues(
          pharmacy: 'صيدلية الزين الحديثة',
          itemName: name,
          price: '135.00 جم',
          code: '6224000437435',
          barcode: '6224000437435',
          expiry: '09/2029',
        );
    final short = await renderDesignLabel(design, withName('AVETRIX 20MG 10TAB'));
    final cut =
        await renderDesignLabel(design, withName('AMOXICILLIN 500MG CAPS 24T'));
    final long = await renderDesignLabel(design,
        withName('AMOXICILLIN 500MG CAPSULES 24 CAPS EXTRA LONG'));
    // The price is turned up the right edge: its rows come from its own y and
    // the sticker's width, and from nothing else on the sticker.
    for (final label in [short, cut, long]) {
      final (top, bottom, _, _) =
          inkOf(label, left: 245, right: 262, until: 78);
      expect(top, 7);
      expect(bottom, 77);
    }
    // The long name is cut at his 28 characters and stays inside the sticker.
    final (top, bottom, left, right) = inkOf(long);
    expect(top, greaterThan(0));
    expect(bottom, lessThan(99));
    expect(left, greaterThan(0));
    expect(right, lessThan(303));
  });

  test('the preview and the printer are the same bytes', () async {
    // The screen draws through renderPage, the job draws through renderLabel.
    // With one sticker to a page they must be the same rows, bit for bit, or
    // he tunes five numbers against a picture that is not what comes out.
    final design = LabelDesign.parse(hisFile)!;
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
    final printed = await renderLabel(template, avetrix, drawBars: true);
    final previewed =
        await renderPage(template, const [avetrix], drawBars: true);
    expect(previewed.width, printed.width);
    expect(previewed.height, printed.height);
    expect(previewed.rows, printed.rows);
  });

  test('his file prints no digits under the bar', () async {
    final design = LabelDesign.parse(hisFile)!;
    final label = await renderDesignLabel(design, avetrix);
    // The bar sits between rows 28 and 61. His file has no text element for
    // the code, so the rows under the bar, where the app's own sticker prints
    // the digits, are empty.
    // Below the pharmacy's name and above the item's name: only the bar.
    var top = -1, bottom = -1;
    for (var y = 26; y <= 79; y++) {
      for (var x = 40; x <= 240; x++) {
        final on =
            (label.rows[y * label.rowBytes + (x >> 3)] & (0x80 >> (x & 7))) != 0;
        if (!on) continue;
        if (top < 0) top = y;
        bottom = y;
      }
    }
    expect(top, 28);
    expect(bottom, 61);
    for (var y = 62; y <= 79; y++) {
      for (var x = 40; x <= 240; x++) {
        final on =
            (label.rows[y * label.rowBytes + (x >> 3)] & (0x80 >> (x & 7))) != 0;
        expect(on, isFalse, reason: 'ink at row $y column $x under the bar');
      }
    }
  });

  test('the design survives the settings table', () {
    final design = LabelDesign.parse(hisFile)!;
    final template = LabelTemplate(
      name: design.name,
      widthMm: design.widthMm,
      heightMm: design.heightMm,
      gapMm: 0,
      perPage: design.perPage,
      autoFit: false,
      design: design,
      fields: design.asFields(),
    );
    final back = LabelTemplate.decodeAll(
        LabelTemplate.encodeAll([template])).single;
    expect(back.design, isNotNull);
    expect(back.design!.elements.length, 5);
    expect(back.design!.elementOf(LabelFieldKind.price)!.angle, 91);
    expect(back.widthMm, 38);
    expect(back.heightMm, 12.5);
    expect(back.perPage, 2);
    expect(back.autoFit, isFalse);
  });
}
