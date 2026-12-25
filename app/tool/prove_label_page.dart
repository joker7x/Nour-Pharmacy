import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/label_bitmap.dart';
import 'package:pharmacy_app/data/label_png.dart';
import 'package:pharmacy_app/data/label_printer.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';
import 'package:pharmacy_app/data/label_tspl.dart';

/// The printed page itself: the page the printer is sent for ONE label, and
/// the page 0.9.31 sent instead. 38 x 25 mm at 8 dots/mm is 304 x 200 dots;
/// the sticker is 38 x 12.5 mm, 304 x 100 dots, in the first cell.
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

Future<Uint8List> scaled(Uint8List png, int factor) async {
  final codec = await ui.instantiateImageCodec(png);
  final frame = await codec.getNextFrame();
  final image = frame.image;
  final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final w = image.width, h = image.height;
  final out = Uint8List(w * factor * h * factor * 4);
  final src = bytes!.buffer.asUint8List();
  for (var y = 0; y < h * factor; y++) {
    for (var x = 0; x < w * factor; x++) {
      final from = ((y ~/ factor) * w + (x ~/ factor)) * 4;
      final to = (y * w * factor + x) * 4;
      out[to] = src[from];
      out[to + 1] = src[from + 1];
      out[to + 2] = src[from + 2];
      out[to + 3] = src[from + 3];
    }
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(out);
  final descriptor = ui.ImageDescriptor.raw(buffer,
      width: w * factor,
      height: h * factor,
      pixelFormat: ui.PixelFormat.rgba8888);
  final scaled = await descriptor.instantiateCodec();
  final shot = await scaled.getNextFrame();
  final encoded = await shot.image.toByteData(format: ui.ImageByteFormat.png);
  return encoded!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('the page for one label', () async {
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
    final template = LabelTemplate.shipped;
    final values = labelValuesFor(item, {'label.pharmacy': 'Basma rateb'});

    // The page as the printer gets it: 38 x 25 mm, 304 x 200 dots, the
    // sticker in the first cell and the second cell empty for one label.
    final sticker = await renderLabel(template, values, drawBars: true);
    LabelBitmap pageOf(List<LabelBitmap> cells) {
      final height = cells.length * sticker.height;
      final rows = Uint8List(sticker.rowBytes * height);
      for (var i = 0; i < cells.length; i++) {
        rows.setRange(i * sticker.rows.length, (i + 1) * sticker.rows.length,
            cells[i].rows);
      }
      return LabelBitmap(
        width: sticker.width,
        height: height,
        rows: rows,
        rotation: sticker.rotation,
        barcodeLeft: sticker.barcodeLeft,
        barcodeTop: sticker.barcodeTop,
        barcodeWidth: sticker.barcodeWidth,
        barcodeHeight: sticker.barcodeHeight,
        barcodeRotation: sticker.barcodeRotation,
      );
    }

    final blank = await renderLabel(
        template, const LabelValues(pharmacy: '', itemName: '', price: ''));
    final page = pageOf([sticker, blank]);
    final png = await dotsToPng(page);
    File('/downloads/proof/label-page-one.png')
        .writeAsBytesSync(await scaled(png, 4));

    // What 0.9.31 sent: the same sticker twice.
    final twice = pageOf([sticker, sticker]);
    final pngTwice = await dotsToPng(twice);
    File('/downloads/proof/label-page-two.png')
        .writeAsBytesSync(await scaled(pngTwice, 4));

    final jobOne = labelPageJob(
      sticker: sticker,
      template: template,
      pages: 1,
      pageWidthMm: 38,
      pageHeightMm: 25,
      cellDots: 100,
      leftDots: 0,
      cells: 1,
    );
    final jobTwo = labelPageJob(
      sticker: sticker,
      template: template,
      pages: 1,
      pageWidthMm: 38,
      pageHeightMm: 25,
      cellDots: 100,
      leftDots: 0,
      cells: 2,
    );
    final textOne = String.fromCharCodes(jobOne.take(200));
    print('PAGE one: bitmaps=${'BITMAP'.allMatches(String.fromCharCodes(jobOne)).length} '
        'bytes=${jobOne.length}');
    print('PAGE two: bitmaps=${'BITMAP'.allMatches(String.fromCharCodes(jobTwo)).length} '
        'bytes=${jobTwo.length}');
    print('PAGE head: ${textOne.split('\r\n').take(6).join(' | ')}');
    print('PAGE size: ${page.width}x${page.height} dots '
        '(${page.width / 8} x ${page.height / 8} mm)');
  });
}
