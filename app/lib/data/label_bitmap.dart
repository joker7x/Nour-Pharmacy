import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// One 38 × 25 mm label, drawn at the printer's own resolution: 203 dpi is
/// 8 dots a millimetre, so 304 × 200 dots, packed one bit a dot.
///
/// The printer has no Arabic font in it, so the words on the label travel as
/// this bitmap and the barcode is left to the printer's own BARCODE command.
const int kLabelDotsWide = 304;
const int kLabelDotsHigh = 200;
const int kLabelRowBytes = kLabelDotsWide ~/ 8;

/// The band the barcode goes in, kept blank here so the printer draws it.
const int kLabelBarcodeTop = 72;
const int kLabelBarcodeHeight = 46;

/// Draws the label and returns it as TSPL bitmap rows: 38 bytes a row, 200
/// rows, the highest bit leftmost, a set bit is ink.
Future<Uint8List> labelDots({
  required String pharmacy,
  required String name,
  required String price,
  String expiry = '',
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(
      recorder,
      Rect.fromLTWH(
          0, 0, kLabelDotsWide.toDouble(), kLabelDotsHigh.toDouble()));
  canvas.drawRect(
      Rect.fromLTWH(
          0, 0, kLabelDotsWide.toDouble(), kLabelDotsHigh.toDouble()),
      Paint()..color = const Color(0xFFFFFFFF));

  void line(
    String text, {
    required double size,
    required double top,
    FontWeight weight = FontWeight.w600,
    int maxLines = 1,
  }) {
    if (text.isEmpty) return;
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'IBM Plex Sans Arabic',
          fontSize: size,
          height: 1.15,
          fontWeight: weight,
          color: const Color(0xFF000000),
        ),
      ),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
      maxLines: maxLines,
      ellipsis: '…',
    )..layout(maxWidth: kLabelDotsWide - 8);
    painter.paint(canvas, Offset((kLabelDotsWide - painter.width) / 2, top));
  }

  line(pharmacy, size: 13, top: 5);
  line(name, size: 17, top: 24, weight: FontWeight.w700, maxLines: 2);
  line(price, size: 26, top: 126, weight: FontWeight.w700);
  if (expiry.isNotEmpty) line('صلاحية $expiry', size: 11, top: 170);

  final picture = recorder.endRecording();
  final image = await picture.toImage(kLabelDotsWide, kLabelDotsHigh);
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  picture.dispose();
  if (data == null) return Uint8List(kLabelRowBytes * kLabelDotsHigh);

  final pixels = data.buffer.asUint8List();
  final rows = Uint8List(kLabelRowBytes * kLabelDotsHigh);
  for (var y = 0; y < kLabelDotsHigh; y++) {
    for (var x = 0; x < kLabelDotsWide; x++) {
      final at = (y * kLabelDotsWide + x) * 4;
      final alpha = pixels[at + 3];
      final luma = (pixels[at] * 299 + pixels[at + 1] * 587 + pixels[at + 2] * 114) ~/ 1000;
      final ink = alpha > 127 && luma < 128;
      if (ink) {
        rows[y * kLabelRowBytes + (x >> 3)] |= 0x80 >> (x & 7);
      }
    }
  }
  return rows;
}
