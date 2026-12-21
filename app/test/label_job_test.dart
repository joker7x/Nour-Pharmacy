import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_bitmap.dart';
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

String hex(Uint8List bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join(' ');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('the label is 38 x 25 mm at 203 dpi: 304 x 200 dots, 38 bytes a row',
      () async {
    final dots = await labelDots(
      pharmacy: 'صيدلية النور',
      name: 'مبيعات غير مكودة',
      price: '1.00 جم',
    );
    expect(kLabelDotsWide, 304, reason: '38 mm x 8 dots');
    expect(kLabelDotsHigh, 200, reason: '25 mm x 8 dots');
    expect(dots.length, 38 * 200);

    final ink = dots.where((b) => b != 0).length;
    expect(ink, greaterThan(50), reason: 'the words are drawn');

    // The bar band is left empty for the printer's own BARCODE command.
    final band = dots.sublist(kLabelBarcodeTop * kLabelRowBytes,
        (kLabelBarcodeTop + kLabelBarcodeHeight) * kLabelRowBytes);
    expect(band.every((b) => b == 0), isTrue,
        reason: 'nothing is drawn where the bar goes');
  });

  test('the job carries his label and the printer does the bar', () async {
    final dots = await labelDots(
      pharmacy: 'صيدلية النور',
      name: 'مبيعات غير مكودة',
      price: '1.00 جم',
    );
    final job = labelJob(dots: dots, code: 'I1');
    final ascii = latin1.decode(job.where((b) => b < 128).toList());

    expect(ascii, contains('SIZE 38 mm, 25 mm\r\n'));
    expect(ascii, contains('GAP 2 mm, 0 mm\r\n'));
    expect(ascii, contains('DIRECTION 0\r\n'));
    expect(ascii, contains('CLS\r\n'));
    expect(ascii, contains('BITMAP 0,0,38,200,0,'));
    expect(ascii, contains('BARCODE 95,72,"128",46,1,0,2,2,"I1"\r\n'));
    expect(ascii, contains('PRINT 1,1\r\n'));
    expect(job.length, greaterThan(7600));
    expect(job.sublist(job.length - 11),
        utf8.encode('PRINT 1,1\r\n').sublist(0, 11));

    // The bitmap sits between its command and the bar command, untouched.
    final head = utf8.encode('SIZE 38 mm, 25 mm\r\nGAP 2 mm, 0 mm\r\n'
        'DIRECTION 0\r\nCLS\r\nBITMAP 0,0,38,200,0,');
    expect(job.sublist(0, head.length), head);
    // TSPL prints a 0 bit and leaves a 1 bit white, so the bytes on the wire
    // are the complement of the label as it is drawn here.
    final wire = job.sublist(head.length, head.length + 7600);
    expect(wire, isNot(dots));
    for (var i = 0; i < 7600; i++) {
      expect(wire[i] ^ 0xFF, dots[i], reason: 'byte $i is inverted');
    }

    // ignore: avoid_print
    print('HEAD ${hex(job.sublist(0, head.length))}');
    // ignore: avoid_print
    print('BITMAP first 24 bytes ${hex(dots.sublist(0, 24))}');
    // ignore: avoid_print
    print('TAIL ${hex(job.sublist(head.length + 7600))}');
    // ignore: avoid_print
    print('JOB BYTES ${job.length}');
  });

  test('three copies are three copies', () async {
    final dots = await labelDots(
        pharmacy: 'صيدلية النور', name: 'أوجمنتين 1 جم', price: '87.50 جم');
    final job = labelJob(dots: dots, code: 'I69881', copies: 3);
    final ascii = latin1.decode(job.where((b) => b < 128).toList());
    expect(ascii, contains('PRINT 3,1\r\n'));
    expect(barcodeModules('I1'), 57);
    expect(barcodeX('I1', 2), 95);
    expect(barcodeModules('1234567890128'), 112);
  });

  test('the label as a picture, to look at', () async {
    final dots = await labelDots(
      pharmacy: 'صيدلية النور',
      name: 'مبيعات غير مكودة',
      price: '1.00 جم',
    );
    final png = await dotsToPng(dots);
    Directory('/downloads/proof').createSync(recursive: true);
    File('/downloads/proof/label-38x25.png').writeAsBytesSync(png);
    expect(png.length, greaterThan(500));
  });
}
