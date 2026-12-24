import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:barcode/barcode.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';
import 'package:pharmacy_app/data/label_tspl.dart';

/// Reads the job back out of the bytes that go down the cable and draws them,
/// so the label can be looked at before paper is spent: the bitmap exactly as
/// the printer will receive it, and the bar the printer will draw itself.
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

/// What the job says, read from the job itself rather than from what built it.
class ParsedJob {
  ParsedJob(this.widthBytes, this.height, this.bits, this.barcode);

  final int widthBytes;
  final int height;
  final Uint8List bits; // as it will leave the phone: 0 = ink
  final List<String> barcode; // x, y, height, narrow, code
}

ParsedJob parse(Uint8List job) {
  final text = latin1.decode(job.where((b) => b < 128).toList());
  final bitmapAt = text.indexOf('BITMAP ');
  final parts = text.substring(bitmapAt + 7).split(',');
  final widthBytes = int.parse(parts[2]);
  final height = int.parse(parts[3]);
  final bits = job.sublist(bitmapAt + 'BITMAP 0,0,$widthBytes,$height,0,'.length,
      bitmapAt + 'BITMAP 0,0,$widthBytes,$height,0,'.length + widthBytes * height);
  final barcode = <String>[];
  final bar = RegExp(r'BARCODE (\d+),(\d+),"128",(\d+),1,(\d+),(\d+),(\d+),"([^"]*)"');
  final match = bar.firstMatch(text);
  if (match != null) {
    barcode.addAll([
      match.group(1)!,
      match.group(2)!,
      match.group(3)!,
      match.group(5)!,
      match.group(7)!,
    ]);
  }
  return ParsedJob(widthBytes, height, bits, barcode);
}

Future<void> draw(ParsedJob job, String path) async {
  final width = job.widthBytes * 8;
  final height = job.height;
  final pixels = Uint8List(width * height * 4);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final bit = job.bits[y * job.widthBytes + (x >> 3)] & (0x80 >> (x & 7)) != 0;
      final ink = !bit; // TSPL: a 0 bit prints
      final at = (y * width + x) * 4;
      final value = ink ? 0 : 255;
      pixels[at] = value;
      pixels[at + 1] = value;
      pixels[at + 2] = value;
      pixels[at + 3] = 255;
    }
  }
  // The bar, drawn from the same numbers the printer is given.
  if (job.barcode.isNotEmpty) {
    final x0 = int.parse(job.barcode[0]);
    final y0 = int.parse(job.barcode[1]);
    final barHeight = int.parse(job.barcode[2]);
    final narrow = int.parse(job.barcode[3]);
    final code = job.barcode[4];
    final bc = Barcode.code128();
    final elements = bc.make(code,
        width: barcodeModules(code) * narrow.toDouble(),
        height: barHeight.toDouble());
    var bar = true;
    for (final element in elements) {
      if (bar) {
        final from = x0 + element.left.round();
        final to = from + element.width.round();
        for (var px = from; px < to; px++) {
          for (var py = y0; py < y0 + barHeight && py < height; py++) {
            if (px < 0 || px >= width) continue;
            final at = (py * width + px) * 4;
            pixels[at] = 0;
            pixels[at + 1] = 0;
            pixels[at + 2] = 0;
          }
        }
      }
      bar = !bar;
    }
    // The readable line under the bars, as text would sit there.
    final textTop = y0 + barHeight + 2;
    if (textTop + 10 < height) {
      for (var i = 0; i < code.length; i++) {
        // a simple mark so the line is visible in the picture
        final px = x0 + i * 8;
        for (var py = textTop; py < textTop + 8; py++) {
          for (var dx = 0; dx < 4; dx++) {
            final at = (py * width + px + dx) * 4;
            if (at + 3 < pixels.length) {
              pixels[at] = 0;
              pixels[at + 1] = 0;
              pixels[at + 2] = 0;
            }
          }
        }
      }
    }
    // ignore: unused_local_variable
    final _ = narrow;
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(pixels);
  final descriptor = ui.ImageDescriptor.raw(buffer,
      width: width, height: height, pixelFormat: ui.PixelFormat.rgba8888);
  final codec = await descriptor.instantiateCodec();
  final frame = await codec.getNextFrame();
  final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
  frame.image.dispose();
  codec.dispose();
  descriptor.dispose();
  Directory('/downloads/proof').createSync(recursive: true);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('the exact job, drawn', () async {
    final label = await labelDots(
      pharmacy: 'صيدلية النور',
      name: 'مبيعات غير مكودة',
      price: '1.00 جم',
    );
    final job = labelJob(
        label: label, code: 'I1', template: const LabelTemplate(name: 't'));
    final parsed = parse(job);
    expect(parsed.widthBytes, 38);
    expect(parsed.height, 200);
    expect(parsed.bits.length, 7600);
    expect(parsed.barcode, isNotEmpty);
    // ignore: avoid_print
    print('JOB bar x=${parsed.barcode[0]} y=${parsed.barcode[1]} '
        'h=${parsed.barcode[2]} narrow=${parsed.barcode[3]} code=${parsed.barcode[4]}');
    await draw(parsed, '/downloads/proof/label-job.png');
  });

  test('an item with a long code, drawn', () async {
    final label = await labelDots(
      pharmacy: 'صيدلية النور',
      name: 'أوجمنتين 1 جم',
      price: '87.50 جم',
    );
    final job = labelJob(
        label: label,
        code: '0100707387769383',
        template: const LabelTemplate(name: 't'));
    await draw(parse(job), '/downloads/proof/label-job-long.png');
  });
}
