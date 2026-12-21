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
/// in its band at that width the bar is left off rather than printed too thin
/// to scan, and [barcodeFits] says so before the job is built.
/// The label the printer is told to expect, taken from the paper and not from
/// the picture: a bitmap that happens to be taller than the paper must never
/// change what size the label is. A half millimetre is sent in dots, because a
/// whole number in millimetres cannot say 12.5 and the printer would guess.
String _sizeLine(LabelTemplate template, LabelBitmap label) {
  final whole = template.widthMm == template.widthMm.roundToDouble() &&
      template.heightMm == template.heightMm.roundToDouble();
  if (whole) {
    return 'SIZE ${template.widthMm.round()} mm, '
        '${template.heightMm.round()} mm';
  }
  final wide = (template.widthMm * 8).round();
  final high = (template.heightMm * 8).round();
  return 'SIZE $wide dot, $high dot';
}

Uint8List labelJob({
  required LabelBitmap label,
  required String code,
  required LabelTemplate template,
  int quietZone = kLabelQuietDots,
}) {
  // The same fitted layout the bitmap was drawn from, so the bar the printer
  // draws lands in the band the bitmap left for it.
  template = template.autoFitLayout();
  final copies = template.copies;
  final narrow = template.narrow;
  final job = BytesBuilder(copy: false)
    ..add(utf8.encode('${_sizeLine(template, label)}\r\n'
        'GAP ${template.gapMm} mm, 0 mm\r\n'
        'DENSITY ${template.density}\r\n'
        'SPEED ${template.speed}\r\n'
        'DIRECTION 0\r\n'
        'CLS\r\n'
        'BITMAP 0,0,${label.rowBytes},${label.height},0,'))
    ..add(tsplBits(label.rows))
    ..add(utf8.encode('\r\n'));
  final field = template.fields
      .where((f) => f.kind == LabelFieldKind.barcode && f.visible)
      .firstOrNull;
  if (field != null &&
      barcodeFits(label, code,
          narrow: narrow,
          quietZone: field.quietZone,
          symbology: field.symbology)) {
    final bar = barPlacement(label, code, narrow: narrow);
    final type = switch (field.symbology) {
      BarcodeSymbology.code128 => '128',
      BarcodeSymbology.ean13 => 'EAN13',
      BarcodeSymbology.code39 => '39',
    };
    job.add(utf8.encode('BARCODE ${bar.x},${bar.y},"$type",'
        '${label.barcodeHeight},${field.showText ? 1 : 0},${bar.rotation},'
        '$narrow,$narrow,"$code"\r\n'));
  }
  job.add(utf8.encode('PRINT $copies,1\r\n'));
  return job.toBytes();
}

/// The quiet zone either side of the bars, in dots: 10 dots is 1.25 mm, the
/// narrowest the Code 128 standard allows at this resolution.
const int kLabelQuietDots = 10;

/// Where the printer is told to start the bars, which way they run, and how
/// long the bar is.
class BarPlacement {
  const BarPlacement(this.x, this.y, this.rotation, this.length);

  final int x;
  final int y;
  final int rotation;
  final int length;
}

/// The BARCODE command's own geometry, worked out from the blank band the
/// renderer left for it.
///
/// TSPL turns a barcode clockwise about the point it is given, so at 90° the
/// bar runs down the page from that point, at 180° it runs back to the left,
/// and at 270° it runs up. The band is centred along its long side either way.
BarPlacement barPlacement(LabelBitmap label, String code,
    {int narrow = 2, int quietZone = kLabelQuietDots}) {
  final length = barcodeModules(code) * narrow;
  final room = barRoom(label);
  final slack = room - length;
  final offset = slack > 0 ? slack ~/ 2 : 0;
  switch (label.barcodeRotation % 360) {
    case 90:
      return BarPlacement(
          label.barcodeLeft + label.barcodeWidth,
          label.barcodeTop + offset,
          90,
          length);
    case 180:
      return BarPlacement(
          label.barcodeLeft + label.barcodeWidth - offset,
          label.barcodeTop + label.barcodeHeight,
          180,
          length);
    case 270:
      return BarPlacement(
          label.barcodeLeft,
          label.barcodeTop + label.barcodeHeight - offset,
          270,
          length);
    default:
      return BarPlacement(
          label.barcodeLeft + offset, label.barcodeTop, 0, length);
  }
}

/// How much room the bars have across the band, in dots.
int barRoom(LabelBitmap label) {
  if (!label.hasBarcode) return 0;
  final turned = label.barcodeRotation % 180 != 0;
  return turned ? label.barcodeHeight : label.barcodeWidth;
}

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
int barcodeModules(String code,
    {BarcodeSymbology symbology = BarcodeSymbology.code128}) {
  switch (symbology) {
    case BarcodeSymbology.ean13:
      // 95 modules: guards and twelve digits of six, a fixed width.
      return 95;
    case BarcodeSymbology.code39:
      // Nine elements a character, three of them wide: about thirteen modules
      // a character, and the printer adds the start and stop itself.
      return (code.length + 2) * 13;
    case BarcodeSymbology.code128:
      break;
  }
  final digits =
      code.isNotEmpty && code.codeUnits.every((c) => c >= 48 && c <= 57);
  final data = digits
      ? (code.length.isEven ? code.length ~/ 2 : 1 + (code.length - 1) ~/ 2)
      : code.length;
  return 11 * (data + 2) + 13;
}

/// Whether the bar can be printed across its band at [narrow] dots a module
/// with a quiet zone either side. Code 128 carries no Arabic and no bytes over
/// 127, so such a code is refused too: a bar that cannot be read back is worse
/// than no bar.
bool barcodeFits(LabelBitmap label, String code,
    {int narrow = 2,
    int quietZone = kLabelQuietDots,
    BarcodeSymbology symbology = BarcodeSymbology.code128}) {
  if (code.isEmpty) return false;
  if (code.codeUnits.any((c) => c > 126)) return false;
  if (!label.hasBarcode) return false;
  if (!symbologyAccepts(symbology, code)) return false;
  final width = barcodeModules(code, symbology: symbology) * narrow;
  return width + quietZone * 2 <= barRoom(label);
}

/// What each symbology will and will not carry. A bar the printer draws but no
/// scanner can read is worse than no bar, so a code that does not fit the
/// symbology is refused before the job is built.
bool symbologyAccepts(BarcodeSymbology symbology, String code) {
  switch (symbology) {
    case BarcodeSymbology.code128:
      return true;
    case BarcodeSymbology.ean13:
      return RegExp(r'^\d{12,13}$').hasMatch(code);
    case BarcodeSymbology.code39:
      return RegExp(r'^[0-9A-Z\-\. \$/+%]+$').hasMatch(code);
  }
}

/// Where the bar starts so that it sits in the middle of the label, at a label
/// that is not turned.
int barcodeX(LabelBitmap label, String code, int narrow) =>
    barPlacement(label, code, narrow: narrow).x;
