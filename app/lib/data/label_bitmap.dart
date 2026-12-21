import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// One label, drawn at the printer's own resolution: 203 dpi is 8 dots a
/// millimetre, so a 38 × 25 mm label is 304 × 200 dots.
///
/// The printer has no Arabic font in it, so the words travel as this bitmap and
/// the barcode is left to the printer's own BARCODE command.
const int kLabelDotsWide = 304;
const int kLabelDotsHigh = 200;

/// The band the barcode goes in, kept blank here so the printer draws it.
const int kLabelBarcodeTop = 72;
const int kLabelBarcodeHeight = 46;

/// A drawn label: its size in dots, the quarter turn it was drawn at, and the
/// rows packed one bit a dot, highest bit leftmost, a set bit is ink.
class LabelBitmap {
  const LabelBitmap({
    required this.width,
    required this.height,
    required this.rows,
    this.rotation = 0,
  });

  final int width;
  final int height;
  final Uint8List rows;
  final int rotation;

  int get rowBytes => width ~/ 8;

  /// The size the printer is told, in millimetres, at 8 dots a millimetre.
  String get sizeCommand {
    final w = (width / 8).round();
    final h = (height / 8).round();
    return 'SIZE $w mm, $h mm';
  }
}

/// Draws the label and returns it as TSPL bitmap rows.
///
/// [rotation] turns the whole label: 0 is 38 mm across and 25 mm down, 90 and
/// 270 stand it on its side, 180 is upside down. Which one is right depends on
/// how the sticker sits in his printer, so it is his to settle rather than
/// mine to guess.
Future<LabelBitmap> labelDots({
  required String pharmacy,
  required String name,
  required String price,
  String expiry = '',
  int rotation = 0,
}) async {
  final turn = ((rotation % 360) + 360) % 360;
  final sideways = turn == 90 || turn == 270;
  final outW = sideways ? kLabelDotsHigh : kLabelDotsWide;
  final outH = sideways ? kLabelDotsWide : kLabelDotsHigh;

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()));
  canvas.drawRect(
      Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
      Paint()..color = const Color(0xFFFFFFFF));

  // The label is always laid out 304 × 200; the turn is applied to the canvas.
  canvas.save();
  canvas.translate(outW / 2, outH / 2);
  canvas.rotate(turn * math.pi / 180);
  canvas.translate(-kLabelDotsWide / 2, -kLabelDotsHigh / 2);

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
  canvas.restore();

  final picture = recorder.endRecording();
  final image = await picture.toImage(outW, outH);
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  picture.dispose();
  final rowBytes = outW ~/ 8;
  final rows = Uint8List(rowBytes * outH);
  if (data == null) {
    return LabelBitmap(
        width: outW, height: outH, rows: rows, rotation: turn);
  }

  final pixels = data.buffer.asUint8List();
  for (var y = 0; y < outH; y++) {
    for (var x = 0; x < outW; x++) {
      final at = (y * outW + x) * 4;
      final alpha = pixels[at + 3];
      final luma = (pixels[at] * 299 + pixels[at + 1] * 587 + pixels[at + 2] * 114) ~/ 1000;
      if (alpha > 127 && luma < 128) {
        rows[y * rowBytes + (x >> 3)] |= 0x80 >> (x & 7);
      }
    }
  }
  return LabelBitmap(width: outW, height: outH, rows: rows, rotation: turn);
}
