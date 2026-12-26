import 'dart:typed_data';
import 'dart:ui' show Rect;

/// One label, drawn at the printer's own resolution: 203 dpi is 8 dots a
/// millimetre, so a 38 × 25 mm label is 304 × 200 dots.
///
/// The printer has no Arabic font in it, so the words travel as this bitmap and
/// the barcode is left to the printer's own BARCODE command.
const int kLabelDotsWide = 304;
const int kLabelDotsHigh = 200;

/// A drawn label: its size in dots, the quarter turn it was drawn at, and the
/// rows packed one bit a dot, highest bit leftmost, a set bit is ink.
class LabelBitmap {
  const LabelBitmap({
    required this.width,
    required this.height,
    required this.rows,
    this.rotation = 0,
    this.barcodeLeft = 0,
    this.barcodeTop = 0,
    this.barcodeWidth = 0,
    this.barcodeHeight = 0,
    this.barcodeRotation = 0,
    this.boxes = const <Rect>[],
  });

  final int width;
  final int height;
  final Uint8List rows;

  /// The quarter turn the label was drawn at, in degrees.
  final int rotation;

  /// Where the bars go, in the dots of *this* bitmap: the band that was left
  /// blank for the printer to fill. [barcodeWidth] runs along the bars,
  /// [barcodeHeight] is the band's thickness, and [barcodeRotation] is the way
  /// the bars have to run so they read along the label once it is turned.
  ///
  /// A zero width means this label carries no barcode.
  final int barcodeLeft;
  final int barcodeTop;
  final int barcodeWidth;
  final int barcodeHeight;
  final int barcodeRotation;

  /// Where each field of the template was drawn, in the label's own dots and
  /// in the order of `template.fields`, so the editor can put a handle on the
  /// field he means instead of guessing from the picture. An empty rect means
  /// that field was not drawn.
  final List<Rect> boxes;

  bool get hasBarcode => barcodeWidth > 0 && barcodeHeight > 0;

  int get rowBytes => width ~/ 8;

  /// The size the printer is told, in millimetres, at 8 dots a millimetre.
  String get sizeCommand {
    final w = (width / 8).round();
    final h = (height / 8).round();
    return 'SIZE $w mm, $h mm';
  }
}
