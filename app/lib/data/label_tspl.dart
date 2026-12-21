import 'dart:convert';
import 'dart:typed_data';

import 'label_bitmap.dart';

/// The TSPL job for one 38 × 25 mm label on the XP-233B.
///
/// The words are a bitmap, because the printer's own font has no Arabic in it.
/// The barcode is the printer's own BARCODE command, because a scanner reads a
/// bar the printer drew far more reliably than one a phone drew. Nothing here
/// goes through Android's print service.
///
/// Two details come straight from TSC's TSPL/TSPL2 programming manual and are
/// easy to get wrong:
///  - In a BITMAP a **0 bit prints** and a 1 bit leaves the paper white, which
///    is the opposite of how the label is drawn in memory. [tsplBits] inverts
///    every byte on the way out.
///  - `DIRECTION 0` prints the buffer the way it is drawn. 1 turns it a half
///    turn, which is what an upside-down label looks like.
Uint8List labelJob({
  required Uint8List dots,
  required String code,
  int copies = 1,
  int narrow = 2,
}) {
  final job = BytesBuilder(copy: false)
    ..add(utf8.encode('SIZE 38 mm, 25 mm\r\n'
        'GAP 2 mm, 0 mm\r\n'
        'DIRECTION 0\r\n'
        'CLS\r\n'
        'BITMAP 0,0,$kLabelRowBytes,$kLabelDotsHigh,0,'))
    ..add(tsplBits(dots))
    ..add(utf8.encode('\r\n'))
    ..add(utf8.encode('BARCODE ${barcodeX(code, narrow)},$kLabelBarcodeTop,'
        '"128",$kLabelBarcodeHeight,1,0,$narrow,$narrow,"$code"\r\n'))
    ..add(utf8.encode('PRINT $copies,1\r\n'));
  return job.toBytes();
}

/// The label as TSPL wants it: one bit a dot, and the bit set means paper.
///
/// The rows in [dots] use the usual "a set bit is ink" convention so they can
/// be drawn and looked at; the printer wants the opposite, so every byte is
/// complemented here, in one place, where a test can see it.
Uint8List tsplBits(Uint8List dots) {
  final out = Uint8List(dots.length);
  for (var i = 0; i < dots.length; i++) {
    out[i] = dots[i] ^ 0xFF;
  }
  return out;
}

/// How wide a Code 128 of [code] is, in modules: a start, the data, a check and
/// a stop of thirteen.
int barcodeModules(String code) {
  final digits = code.isNotEmpty && code.codeUnits.every((c) => c >= 48 && c <= 57);
  final data = digits
      ? (code.length.isEven ? code.length ~/ 2 : 1 + (code.length - 1) ~/ 2)
      : code.length;
  return 11 * (data + 2) + 13;
}

/// Where the bar starts so that it sits in the middle of the label.
int barcodeX(String code, int narrow) {
  final width = barcodeModules(code) * narrow;
  final x = (kLabelDotsWide - width) ~/ 2;
  return x < 0 ? 0 : x;
}
