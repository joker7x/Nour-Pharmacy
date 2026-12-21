import 'dart:convert';
import 'dart:typed_data';

import 'label_bitmap.dart';
import 'label_template.dart';

/// The TSPL job for one label on the XP-233B.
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
///    turn, which is what an upside-down label looks like. The quarter turns are
///    done in the bitmap itself, not with DIRECTION.
///
/// [code] is printed as a Code 128 at [narrow] dots a module. When it cannot fit
/// across the label at that width the bar is left off rather than printed too
/// thin to scan, and [barcodeFits] says so before the job is built.
Uint8List labelJob({
  required LabelBitmap label,
  required String code,
  required LabelTemplate template,
  int quietZone = kLabelQuietDots,
}) {
  final copies = template.copies;
  final narrow = template.narrow;
  final job = BytesBuilder(copy: false)
    ..add(utf8.encode('${label.sizeCommand}\r\n'
        'GAP ${template.gapMm} mm, 0 mm\r\n'
        'DENSITY ${template.density}\r\n'
        'SPEED ${template.speed}\r\n'
        'DIRECTION 0\r\n'
        'CLS\r\n'
        'BITMAP 0,0,${label.rowBytes},${label.height},0,'))
    ..add(tsplBits(label.rows))
    ..add(utf8.encode('\r\n'));
  if (label.barcodeHeight > 0 &&
      barcodeFits(label, code, narrow: narrow, quietZone: quietZone)) {
    job.add(utf8.encode('BARCODE ${barcodeX(label, code, narrow)},'
        '${label.barcodeTop},"128",${label.barcodeHeight},1,0,'
        '$narrow,$narrow,"$code"\r\n'));
  }
  job.add(utf8.encode('PRINT $copies,1\r\n'));
  return job.toBytes();
}

/// The quiet zone either side of the bars, in dots: 10 dots is 1.25 mm, the
/// narrowest the Code 128 standard allows at this resolution.
const int kLabelQuietDots = 10;

/// The label as TSPL wants it: one bit a dot, and the bit set means paper.
///
/// The rows in [label] use the usual "a set bit is ink" convention so they can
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
/// a stop of thirteen. Digits pair up into code set C, so a run of digits is
/// half the symbols.
int barcodeModules(String code) {
  final digits = code.isNotEmpty && code.codeUnits.every((c) => c >= 48 && c <= 57);
  final data = digits
      ? (code.length.isEven ? code.length ~/ 2 : 1 + (code.length - 1) ~/ 2)
      : code.length;
  return 11 * (data + 2) + 13;
}

/// Whether the bar can be printed across the label at [narrow] dots a module
/// with a quiet zone either side. Code 128 carries no Arabic and no bytes over
/// 127, so such a code is refused too: a bar that cannot be read back is worse
/// than no bar.
bool barcodeFits(LabelBitmap label, String code,
    {int narrow = 2, int quietZone = kLabelQuietDots}) {
  if (code.isEmpty) return false;
  if (code.codeUnits.any((c) => c > 126)) return false;
  final width = barcodeModules(code) * narrow;
  return width + quietZone * 2 <= label.width;
}

/// Where the bar starts so that it sits in the middle of the label.
int barcodeX(LabelBitmap label, String code, int narrow) {
  final width = barcodeModules(code) * narrow;
  final x = (label.width - width) ~/ 2;
  return x < 0 ? 0 : x;
}
