import 'dart:convert';
import 'dart:typed_data';

import 'label_bitmap.dart';

/// The TSPL job for one 38 × 25 mm label on the XP-233B.
///
/// The words are a bitmap, because the printer's own font has no Arabic in it.
/// The barcode is the printer's own BARCODE command, because a scanner reads a
/// bar the printer drew far more reliably than one a phone drew. Nothing here
/// goes through Android's print service.
Uint8List labelJob({
  required Uint8List dots,
  required String code,
  int copies = 1,
  int narrow = 2,
}) {
  final job = BytesBuilder(copy: false)
    ..add(utf8.encode('SIZE 38 mm, 25 mm\r\n'
        'GAP 2 mm, 0 mm\r\n'
        'DIRECTION 1\r\n'
        'CLS\r\n'
        'BITMAP 0,0,$kLabelRowBytes,$kLabelDotsHigh,0,'))
    ..add(dots)
    ..add(utf8.encode('\r\n'))
    ..add(utf8.encode('BARCODE ${barcodeX(code, narrow)},$kLabelBarcodeTop,'
        '"128",$kLabelBarcodeHeight,1,0,$narrow,$narrow,"$code"\r\n'))
    ..add(utf8.encode('PRINT $copies,1\r\n'));
  return job.toBytes();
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
