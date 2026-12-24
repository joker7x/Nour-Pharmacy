import 'dart:convert';
import 'dart:typed_data';

import 'barcode_fit.dart';

export 'barcode_fit.dart' show symbologyAccepts;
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
  // One sticker, at its own size. The page a design file describes is not the
  // paper the printer feeds: a gap roll indexes sticker by sticker, so telling
  // the printer a page size makes every copy drift a little further down the
  // roll until the print walks onto the sticker beneath.
  final wide = template.widthMm;
  // A gap he set by hand is the distance from the top of one sticker to the
  // top of the next, and the job then declares that whole length and asks the
  // printer to index nothing (GAP 0): the feed is fixed, so the printer's
  // stored calibration and its sensor cannot move it. The design sits at the
  // top of that length, where the sticker is.
  //
  // Zero means «تلقائي»: the sticker alone, and the printer indexes by the gap
  // it measured for itself.
  final high = template.heightMm +
      (template.blindFeed && template.gapMm > 0 ? template.gapMm : 0);
  final whole = wide == wide.roundToDouble() && high == high.roundToDouble();
  if (whole) return 'SIZE ${wide.round()} mm, ${high.round()} mm';
  return 'SIZE ${(wide * 8).round()} dot, ${(high * 8).round()} dot';
}

Uint8List labelJob({
  required LabelBitmap label,
  required String code,
  required LabelTemplate template,
  int quietZone = kLabelQuietDots,
  bool allowEan = true,
  /// True when the bars are already drawn in [label]: then the printer is sent
  /// nothing but the picture, exactly as a browser prints a sticker. No
  /// BARCODE, no TEXT, nothing for the printer to interpret.
  bool barsInBitmap = false,
  /// How many stickers to print. One job, one sticker, repeated: the printer
  /// advances to the next gap itself between copies, so ten come out as ten
  /// consecutive stickers with nothing skipped and no blank between them.
  int? copies,
}) {
  // The same fitted layout the bitmap was drawn from, so the bar the printer
  // draws lands in the band the bitmap left for it.
  template = template.autoFitLayout();
  final count = copies ?? template.copies;
  final job = BytesBuilder(copy: false)
    ..add(utf8.encode('${_sizeLine(template, label)}\r\n'
        // A number in the field makes the job continuous: the length above is
        // already the sticker plus his gap, so the printer feeds exactly that
        // and asks its sensor nothing. «تلقائي» declares the roll's own 2 mm
        // and lets the printer index by it.
        'GAP ${_gapField(template)} mm, 0 mm\r\n'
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
  // The bar is fitted to the band it has: the widest module that keeps the
  // whole bar, quiet zone included, inside the label. A bar that would not fit
  // is not split across two bars; it is left off, and the caller says why.
  final fit = field == null
      ? null
      : fitBarcode(code,
          room: barRoom(label),
          quiet: field.quietZone,
          asked: field.symbology,
          // The composite payload is digits, and a 13-digit one could pass for
          // an EAN by accident: it is a payload, not a box code, so it stays
          // a Code 128.
          allowEan: allowEan);
  if (field != null && fit != null && !barsInBitmap) {
    final bar = barPlacement(label, fit.value,
        narrow: fit.module,
        quietZone: field.quietZone,
        symbology: fit.symbology);
    final type = switch (fit.symbology) {
      BarcodeSymbology.code128 => '128',
      BarcodeSymbology.ean13 => 'EAN13',
      BarcodeSymbology.code39 => '39',
      BarcodeSymbology.itf => 'I2OF5',
    };
    job.add(utf8.encode('BARCODE ${bar.x},${bar.y},"$type",'
        '${label.barcodeHeight},'
        '${field.showText && !template.shortRoll ? 1 : 0},${bar.rotation},'
        '${fit.module},${fit.module},"${fit.value}"\r\n'));
  }
  job.add(utf8.encode('PRINT 1,$count\r\n'));
  return job.toBytes();
}

/// A calibration job: the printer measures the gap between its own stickers
/// and stores the result, which is the one number neither the design file nor
/// the app can know.

/// What goes on the GAP line. The gap the file gave him when there is one, so
/// the printer looks for the white space the paper actually has; 0 when the
/// feed is blind, because the length above is already the whole pitch; 2 mm
/// only when nothing has said otherwise.
String _gapField(LabelTemplate template) {
  if (template.blindFeed) return '0';
  final gap = template.gapMm > 0 ? template.gapMm : 2.0;
  return gap == gap.roundToDouble()
      ? '${gap.round()}'
      : gap.toStringAsFixed(1);
}

/// Where the two stickers of a page sit, and how long the page is.
///
/// One number drives all of it: the gap he sets in «الفراغ بين الليبلين». The
/// second sticker's top is one sticker plus that gap below the first, and the
/// page is two of those cells, so the feed and the cells can never disagree.
/// At gap 0 the second sticker is 100 dots down and the page is 25 mm; at
/// 1.5 mm it is 112 dots down and the page is 28 mm.
({double pageWidthMm, double pageHeightMm, int cellDots, int leftDots})
    pageGeometry(LabelTemplate template) {
  final design = template.design;
  final pitch = template.heightMm + template.gapMm;
  return (
    pageWidthMm: design == null ? template.widthMm + 3 : design.pageWidthCm * 10,
    pageHeightMm: pitch * 2,
    cellDots: (pitch * 8).round(),
    leftDots: design == null ? 12 : (design.leftMarginCm * 80).round(),
  );
}

/// One page of his paper: two stickers, one above the other, at the pitch his
/// own design file declares.
///
/// This is the job his old software sends. PharmaFly never printed a sticker;
/// it printed a page 41 x 28 mm holding two 38 x 12.5 mm labels, and the
/// printer's media is set to that page. Sending one 12.5 mm sticker made the
/// printer feed the 28 mm it knows and leave the rest of the page blank, which
/// is the print, blank, print, blank he has been photographing.
///
/// [cellDots] is the distance from the top of the first sticker to the top of
/// the second: 14 mm on his file, which is the sticker plus its 1.5 mm gap.
/// An odd number of stickers leaves the last cell of the last page empty, the
/// way his own software leaves it.
Uint8List labelPageJob({
  required LabelBitmap sticker,
  required LabelTemplate template,
  required int pages,
  required double pageWidthMm,
  required double pageHeightMm,
  required int cellDots,
  required int leftDots,
}) {
  final count = pages < 1 ? 1 : pages;
  final job = BytesBuilder(copy: false)
    ..add(utf8.encode('SIZE ${_mm(pageWidthMm)}, ${_mm(pageHeightMm)}\r\n'
        // The page length already is the whole pitch of two stickers, so the
        // printer is asked to index nothing and feeds exactly that.
        'GAP 0 mm, 0 mm\r\n'
        'DENSITY ${template.density}\r\n'
        'SPEED ${template.speed}\r\n'
        'DIRECTION 0\r\n'
        'CLS\r\n'));
  for (final top in [0, cellDots]) {
    job
      ..add(utf8.encode(
          'BITMAP $leftDots,$top,${sticker.rowBytes},${sticker.height},0,'))
      ..add(tsplBits(sticker.rows))
      ..add(utf8.encode('\r\n'));
  }
  job.add(utf8.encode('PRINT 1,$count\r\n'));
  return job.toBytes();
}

/// A whole number of millimetres where it can be one, so the line reads the
/// way the paper is described on the box.
String _mm(double value) => value == value.roundToDouble()
    ? '${value.round()} mm'
    : '${value.toStringAsFixed(1)} mm';

Uint8List calibrateJob() => Uint8List.fromList(utf8.encode('GAPDETECT\r\n'));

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
    {int narrow = 2,
    int quietZone = kLabelQuietDots,
    BarcodeSymbology symbology = BarcodeSymbology.code128}) {
  final length = barcodeModules(code, symbology: symbology) * narrow;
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

/// How wide a bar of [code] is, in modules. One answer for the whole app: the
/// fit, the placement and the printer's own command all read it here, so the
/// bar cannot be one width in the picture and another on the paper.
int barcodeModules(String code,
        {BarcodeSymbology symbology = BarcodeSymbology.code128}) =>
    modulesFor(code, symbology);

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
  final fit = fitBarcode(code,
      room: barRoom(label),
      quiet: quietZone,
      minModule: narrow,
      asked: symbology);
  return fit != null;
}

/// Where the bar starts so that it sits in the middle of the label, at a label
/// that is not turned.
int barcodeX(LabelBitmap label, String code, int narrow) =>
    barPlacement(label, code, narrow: narrow).x;
