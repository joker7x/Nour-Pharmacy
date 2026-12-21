import 'dart:typed_data';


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
    this.barcodeTop = 0,
    this.barcodeHeight = 0,
  });

  final int width;
  final int height;
  final Uint8List rows;
  final int rotation;

  /// Where the printer is told to draw the bars, and how tall. Zero height
  /// means this label carries no barcode.
  final int barcodeTop;
  final int barcodeHeight;

  int get rowBytes => width ~/ 8;

  /// The size the printer is told, in millimetres, at 8 dots a millimetre.
  String get sizeCommand {
    final w = (width / 8).round();
    final h = (height / 8).round();
    return 'SIZE $w mm, $h mm';
  }
}
