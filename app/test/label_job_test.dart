import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';
import 'package:pharmacy_app/data/label_png.dart';
import 'package:pharmacy_app/data/label_tspl.dart';

/// The label the printer is asked for, byte for byte, without a printer: the
/// size, the bitmap it carries, the bar the printer draws itself, and the copy
/// count. His own test label is the case here.
Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    final bytes = File(file).readAsBytesSync();
    arabic.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await arabic.load();
}

String hex(Iterable<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join(' ');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('the label is 38 x 25 mm at 203 dpi: 304 x 200 dots, 38 bytes a row',
      () async {
    final label = await labelDots(
      pharmacy: 'صيدلية النور',
      name: 'مبيعات غير مكودة',
      price: '1.00 جم',
    );
    expect(label.width, 304, reason: '38 mm x 8 dots');
    expect(label.height, 200, reason: '25 mm x 8 dots');
    expect(label.rowBytes, 38);
    expect(label.rows.length, 38 * 200);
    expect(label.sizeCommand, 'SIZE 38 mm, 25 mm');

    final ink = label.rows.where((b) => b != 0).length;
    expect(ink, greaterThan(50), reason: 'the words are drawn');

    // The bar band is left empty for the printer's own BARCODE command.
    final band = label.rows.sublist(
        label.barcodeTop * label.rowBytes,
        (label.barcodeTop + label.barcodeHeight) * label.rowBytes);
    expect(band.every((b) => b == 0), isTrue,
        reason: 'nothing is drawn where the bar goes');
  });

  // This one runs on the app's default paper (38 x 25), not on his 38 x 12.5
  // roll: the numbers below are that paper's. His roll is asserted in "the
  // printer is sent one picture and nothing to interpret", which is the job
  // that actually goes to his printer: SIZE 304 dot, 100 dot.
  test('the job carries his label, and the printer does the bar', () async {
    final label = await labelDots(
      pharmacy: 'صيدلية النور',
      name: 'مبيعات غير مكودة',
      price: '1.00 جم',
    );
    final job = labelJob(
        label: label, code: 'I1', template: const LabelTemplate(name: 't'));
    final ascii = latin1.decode(job.where((b) => b < 128).toList());

    // The sticker's own length, and the gap on its own line: a job with no
    // GAP line is a continuous job, and the printer then ignores its sensor.
    // 25 mm here is the default paper this test builds; his roll is 12.5.
    expect(ascii, contains('SIZE 38 mm, 25 mm\r\n'));
    expect(ascii, contains('GAP 2 mm, 0 mm\r\n'));
    expect(ascii, contains('DIRECTION 0\r\n'));
    expect(ascii, contains('CLS\r\n'));
    expect(ascii, contains('BITMAP 0,0,38,200,0,'));
    expect(ascii, contains('DENSITY 8\r\n'));
    expect(ascii, contains('SPEED 4\r\n'));
    final bar = RegExp(r'BARCODE [0-9]+,[0-9]+,"128",[0-9]+,1,0,3,3,"I1"')
        .firstMatch(ascii);
    expect(bar, isNotNull);
    expect(ascii, contains('PRINT 1,1\r\n'));

    final head = utf8.encode('SIZE 38 mm, 25 mm\r\n'
        'GAP 2 mm, 0 mm\r\n'
        'DENSITY 8\r\nSPEED 4\r\n'
        'DIRECTION 0\r\nCLS\r\nBITMAP 0,0,38,200,0,');
    expect(job.sublist(0, head.length), head);

    // TSPL prints a 0 bit and leaves a 1 bit white, so the bytes on the wire
    // are the complement of the label as it is drawn here.
    final wire = job.sublist(head.length, head.length + 7600);
    expect(wire, isNot(label.rows));
    for (var i = 0; i < 7600; i++) {
      expect(wire[i] ^ 0xFF, label.rows[i], reason: 'byte $i is inverted');
    }

    // ignore: avoid_print
    print('HEAD ${hex(job.sublist(0, head.length))}');
    // ignore: avoid_print
    print('TAIL ${hex(job.sublist(head.length + 7600))}');
    // ignore: avoid_print
    print('JOB BYTES ${job.length}');
  });

  test('his file gap is what the job declares, and the blind feed is GAP 0',
      () async {
    // 3.8 x 1.25 cm labels on a 4.1 x 2.8 cm page holding two of them: a cell
    // is 14 mm, so the white space between two stickers is 1.5 mm, not the
    // 2 mm the app had been guessing. The job declares that gap and one
    // sticker's length.
    final template = LabelTemplate.ringzRoll
        .copyWith(gapMm: 1.5, perPage: 1)
        .autoFitLayout();
    final label = await renderLabel(
        template,
        const LabelValues(
          pharmacy: 'صيدلية النور',
          itemName: 'ABIMOL 500MG 20TAB',
          price: '87.50 جم',
          code: '6224000437435',
          barcode: '6224000437435',
        ),
        drawBars: true);
    final job = labelJob(
        label: label,
        code: '6224000437435',
        template: template,
        barsInBitmap: true,
        copies: 1);
    final ascii = latin1.decode(job.where((b) => b < 128).toList());
    expect(ascii, contains('SIZE 304 dot, 100 dot\r\n'));
    expect(ascii, contains('GAP 1.5 mm, 0 mm\r\n'));
    expect(ascii, contains('BITMAP 0,0,38,100,0,'));
    expect(ascii, contains('PRINT 1,1\r\n'));

    // The fallback: the whole pitch as one length, and GAP 0 so the printer
    // feeds it blind, whatever it thinks the paper is.
    final blind = labelJob(
        label: label,
        code: '6224000437435',
        template: template.copyWith(blindFeed: true),
        barsInBitmap: true,
        copies: 1);
    final blindAscii = latin1.decode(blind.where((b) => b < 128).toList());
    expect(blindAscii, contains('SIZE 38 mm, 14 mm\r\n'));
    expect(blindAscii, contains('GAP 0 mm, 0 mm\r\n'));
    expect(blindAscii, contains('BITMAP 0,0,38,100,0,'));
    expect(blindAscii, contains('PRINT 1,1\r\n'));
  });

  test('a page carries two stickers, at the pitch his file declares', () async {
    // His paper is a page, not a sticker: 41 x 28 mm with two 38 x 12.5 mm
    // labels, one above the other, the second 14 mm below the first. Ten
    // stickers are five pages, and the printer feeds 28 mm a page.
    final template = LabelTemplate.ringzRoll
        .copyWith(gapMm: 1.5, perPage: 1)
        .autoFitLayout();
    final sticker = await renderLabel(
        template,
        const LabelValues(
          pharmacy: 'صيدلية النور',
          itemName: 'ABIMOL 500MG 20TAB',
          price: '87.50 جم',
          code: '6224000437435',
          barcode: '6224000437435',
        ),
        drawBars: true);
    final job = labelPageJob(
      sticker: sticker,
      template: template,
      pages: 5,
      pageWidthMm: 41,
      pageHeightMm: 28,
      cellDots: 112,
      leftDots: 12,
    );
    final ascii = latin1.decode(job.where((b) => b < 128).toList());
    expect(ascii, contains('SIZE 41 mm, 28 mm\r\n'));
    expect(ascii, contains('GAP 0 mm, 0 mm\r\n'));
    expect(ascii, contains('BITMAP 12,0,38,100,0,'));
    expect(ascii, contains('BITMAP 12,112,38,100,0,'));
    expect(ascii, contains('PRINT 1,5\r\n'));
    // Two stickers on the page, so twice the picture and nothing else.
    expect(RegExp('BITMAP').allMatches(ascii).length, 2);
    expect(RegExp('PRINT').allMatches(ascii).length, 1);
  });

  test('the page follows the gap field: 25 mm at 0, 28 mm at 1.5', () async {
    // One number drives the page: the gap. Nothing here is a constant.
    final none = pageGeometry(LabelTemplate.ringzRoll.copyWith(gapMm: 0));
    expect(none.cellDots, 100, reason: '12.5 mm at gap 0');
    expect(none.pageHeightMm, 25);
    final his = pageGeometry(LabelTemplate.ringzRoll.copyWith(gapMm: 1.5));
    expect(his.cellDots, 112, reason: '12.5 + 1.5 mm');
    expect(his.pageHeightMm, 28);
  });

  test('a quarter turn on strip paper is refused, not printed sideways',
      () async {
    // A turned 38 x 25 label is 25 wide and 38 tall: taller than the label, so
    // the printer would run it across the gap and the label comes out rotated.
    // The paper wins.
    final label = await labelDots(
        pharmacy: 'صيدلية النور', name: 'أوجمنتين 1 جم', price: '87.50 جم',
        rotation: 90);
    expect(label.width, 304);
    expect(label.height, 200);
    expect(label.rowBytes, 38);
    expect(label.sizeCommand, 'SIZE 38 mm, 25 mm');
  });

  test('a quarter turn on square paper is still a turn', () async {
    final label = await labelDots(
        pharmacy: 'صيدلية النور', name: 'أوجمنتين 1 جم', price: '87.50 جم',
        rotation: 90, square: true);
    expect(label.width, 304);
    expect(label.height, 304);
  });

  test('three copies are three copies', () async {
    final label = await labelDots(
        pharmacy: 'صيدلية النور', name: 'أوجمنتين 1 جم', price: '87.50 جم');
    final job = labelJob(
        label: label,
        code: 'I69881',
        template: const LabelTemplate(name: 't', copies: 3));
    final ascii = latin1.decode(job.where((b) => b < 128).toList());
    // One label set, three copies: the printer feeds to the next gap itself,
    // so the three come out as three consecutive stickers.
    expect(ascii, contains('PRINT 1,3\r\n'));
    // A start, two characters, a check and a stop: five symbols of eleven
    // modules, and thirteen for the stop.
    expect(barcodeModules('I1'), 68);
    expect(barcodeX(label, 'I1', 2), 84);
  });

  test('a code too long for the label gets no bar instead of a thin one',
      () async {
    final label = await labelDots(
        pharmacy: 'صيدلية النور', name: 'أوجمنتين 1 جم', price: '87.50 جم');
    // Twelve digits fit, because Code 128 pairs them up.
    expect(barcodeFits(label, '010070738776'), isTrue);
    // Sixteen digits are 268 dots at two dots a module, and the band is 280:
    // it still fits, with four dots of white either side.
    expect(barcodeFits(label, '0100707387769383'), isTrue);
    // Eighteen digits are 290 dots and no longer fit inside the band.
    expect(barcodeFits(label, '010070738776938307'), isFalse);
    expect(barcodeFits(label, ']C16224008407430'), isFalse);
    expect(barcodeFits(label, 'د}16225000052949'), isFalse);
    final job = labelJob(
        label: label,
        code: ']C16224008407430',
        template: const LabelTemplate(name: 't'));
    final ascii = latin1.decode(job.where((b) => b < 128).toList());
    expect(ascii.contains('BARCODE'), isFalse);
    expect(ascii, contains('PRINT 1,1\r\n'));
  });

  test('the label as a picture, to look at', () async {
    for (final turn in const [0, 90]) {
      final label = await labelDots(
        pharmacy: 'صيدلية النور',
        name: 'مبيعات غير مكودة',
        price: '1.00 جم',
        rotation: turn,
      );
      final png = await dotsToPng(label);
      Directory('/downloads/proof').createSync(recursive: true);
      File('/downloads/proof/label-$turn.png').writeAsBytesSync(png);
      expect(png.length, greaterThan(500));
    }
  });

  test('the printer is sent one picture and nothing to interpret', () async {
    // The label software he was shown rasterizes the sticker in the browser
    // and the driver prints the image. The app does the same: the bars are
    // drawn into the bitmap, and no BARCODE command goes on the wire.
    // His own roll, so the picture asserted here is the sticker he prints:
    // 304 x 100 dots, not the 38 x 25 label.
    final template = LabelTemplate.ringzRoll.autoFitLayout();
    final label = await renderLabel(
        template,
        const LabelValues(
          pharmacy: 'صيدلية النور',
          itemName: 'ABIMOL 500MG 20TAB',
          price: '87.50 جم',
          code: '6224000437435',
          barcode: '6224000437435',
        ),
        drawBars: true);
    final job = labelJob(
        label: label,
        code: '6224000437435',
        template: template,
        barsInBitmap: true);
    final ascii = latin1.decode(job.where((b) => b < 128).toList());
    expect(ascii, isNot(contains('BARCODE')));
    expect(ascii, isNot(contains('TEXT')));
    expect(ascii, contains('CLS\r\n'));
    expect(ascii, contains('SIZE 304 dot, 100 dot\r\n'));
    expect(ascii, contains('GAP 2 mm, 0 mm\r\n'));
    expect(ascii, contains('BITMAP 0,0,38,100,0,'));
    expect(ascii, contains('PRINT 1,1\r\n'));

    // The bars are in the picture: the band is not blank.
    var ink = 0;
    for (var y = label.barcodeTop;
        y < label.barcodeTop + label.barcodeHeight;
        y++) {
      for (var x = label.barcodeLeft;
          x < label.barcodeLeft + label.barcodeWidth;
          x++) {
        if (label.rows[y * label.rowBytes + (x >> 3)] & (0x80 >> (x & 7)) !=
            0) {
          ink++;
        }
      }
    }
    expect(ink, greaterThan(1000), reason: 'the bars are drawn in the bitmap');
  });
}
