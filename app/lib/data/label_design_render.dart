import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:barcode/barcode.dart' as bc;
import 'package:flutter/widgets.dart';

import 'barcode_fit.dart';
import 'label_bitmap.dart';
import 'label_design.dart';
import 'label_template.dart';

/// Draws a label from his own design file, element by element, where the file
/// puts them.
///
/// Nothing here lays anything out: the position, the size, the turn and the
/// alignment all come from the design. The one decision that is not the file's
/// is the bar's module width, because the format carries none: the symbol is
/// drawn at two dots a module and centred, so it stays a bar a scanner reads
/// instead of a comb stretched across the sticker.
///
/// Returns the rectangle the bars took, in the canvas's own dots.
Rect paintDesignLabel(
  Canvas canvas,
  LabelDesign design,
  LabelValues values, {
  required bool drawBars,
  Offset origin = Offset.zero,
  bool sample = false,
}) {
  final width = design.widthCm * kDotsPerCm;
  // The turned columns own their edges of the sticker. The bar is centred in
  // what is left between them, never under them: the file gives the symbol a
  // position but no width, and a bar that runs into the price column is a bar
  // no scanner reads.
  var leftEdge = 0.0;
  var rightEdge = width;
  for (final element in design.elements) {
    if (!element.turned) continue;
    final kind = element.kind;
    if (kind == null || kind == LabelFieldKind.barcode) continue;
    final text = sample ? element.sample : _textFor(element, values);
    if (text.isEmpty) continue;
    // A turned column is as wide as its type is tall; the line box is a
    // shade taller than the ink, and reserving that would take the width the
    // bar needs.
    final half = element.sizePt * kDotsPerPt / 2;
    final centre = origin.dx + element.xCm * kDotsPerCm;
    if (element.xCm < design.widthCm / 2) {
      final edge = centre + half;
      if (edge > leftEdge) leftEdge = edge;
    } else {
      final edge = centre - half;
      if (edge < rightEdge) rightEdge = edge;
    }
  }
  var band = Rect.zero;
  for (final element in design.elements) {
    final kind = element.kind;
    if (kind == null) continue;
    final x = origin.dx + element.xCm * kDotsPerCm;
    final y = origin.dy + element.yCm * kDotsPerCm;
    final size = element.sizePt * kDotsPerPt;
    if (kind == LabelFieldKind.barcode) {
      if (!drawBars) continue;
      band = _paintBars(canvas, element, values, y, size, leftEdge, rightEdge,
          origin);
      continue;
    }
    final text = sample ? element.sample : _textFor(element, values);
    if (text.isEmpty) continue;
    // A sticker with no item on it prints nothing at all: the design's own
    // mark would otherwise sit alone on a blank label.
    if (!sample &&
        element.kind == LabelFieldKind.freeText &&
        values.itemName.isEmpty &&
        values.code.isEmpty &&
        values.pharmacy.isEmpty) {
      continue;
    }
    _paintText(canvas, text, x, y, size, element, width, origin,
        height: design.heightCm * kDotsPerCm,
        spanLeft: leftEdge,
        spanRight: rightEdge);
  }
  return band;
}

/// What one element carries on a real sticker.
String _textFor(LabelDesignElement element, LabelValues values) {
  return switch (element.kind!) {
    LabelFieldKind.pharmacy => values.pharmacy,
    // His own software cuts the item name at 28 characters rather than
    // shrinking it forever: main.ini carries LabelsItemNameLength=28. The
    // price and the expiry are never cut - a wrong price is worse than a small
    // one - so they shrink to the floor and stay there.
    LabelFieldKind.itemName => _cutName(values.itemName.toUpperCase()),
    LabelFieldKind.price =>
      values.price.replaceAll(RegExp(r'[^0-9.]'), ''),
    LabelFieldKind.expiry => shortExpiry(values.expiry),
    LabelFieldKind.code => values.code,
    LabelFieldKind.batch => values.batch,
    LabelFieldKind.freeText => element.sample,
    LabelFieldKind.barcode => '',
  };
}

/// The item name as his program prints it: twenty-eight characters, no more.
String _cutName(String name) {
  final runes = name.runes.toList();
  if (runes.length <= kItemNameLength) return name;
  return String.fromCharCodes(runes.take(kItemNameLength)).trimRight();
}

/// The length his own software keeps of an item's name.
const int kItemNameLength = 28;

/// 06/2028 becomes 06-28: the shape his own stickers print.
String shortExpiry(String expiry) {
  final match = RegExp(r'(\d{1,2})\s*[/\-.]\s*(\d{2,4})').firstMatch(expiry);
  if (match == null) return '';
  final month = match.group(1)!.padLeft(2, '0');
  final year = match.group(2)!;
  return '$month-${year.length == 4 ? year.substring(2) : year}';
}

/// One line where the file puts it. A turned line runs up the sticker from the
/// point the file gives, which is how his price and expiry columns print.
/// The smallest a line is allowed to shrink to: below this it is not worth
/// printing, and the design's own size is kept as far as it can be.
const double kMinTypeDots = 7;
const double kShrinkFloor = 0.6;

TextPainter _measure(String text, LabelDesignElement element, double size) =>
    TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'IBM Plex Sans Arabic',
          fontSize: size,
          height: 1.0,
          fontWeight: element.bold ? FontWeight.w700 : FontWeight.w400,
          color: const Color(0xFF000000),
        ),
      ),
      textDirection: TextDirection.rtl,
      maxLines: 1,
    )..layout();

/// The type size that lets [text] sit whole inside the sticker, starting from
/// the size the file asks for and shrinking until it fits. Nothing is ever
/// clipped, wrapped or moved: a price with a digit missing is worse than a
/// price set a point smaller.
double fitTypeSize(
  String text,
  LabelDesignElement element,
  double startSize, {
  required double labelWidth,
  required double labelHeight,
}) {
  final floor = startSize * kShrinkFloor < kMinTypeDots
      ? kMinTypeDots
      : startSize * kShrinkFloor;
  var size = startSize;
  for (var i = 0; i < 24; i++) {
    final painter = _measure(text, element, size);
    final fits = element.turned
        // A turned line runs up the sticker from its y, so its length has to
        // fit above that point and its thickness inside the sticker's width.
        ? painter.width <= element.yCm * kDotsPerCm - 4 &&
            painter.height <= labelWidth - 2
        : painter.width <= labelWidth - 6 &&
            element.yCm * kDotsPerCm + painter.height <= labelHeight - 2;
    if (fits || size <= floor) {
      return size < floor ? floor : size;
    }
    size = size * 0.94;
    if (size < floor) size = floor;
  }
  return size;
}

/// Which way a line of the sticker reads. A turned column always reads the
/// way the canvas rotation was built for; the horizontal line follows its
/// script, so a Latin name is cut at its end and the ellipsis lands there.
TextDirection textDirectionFor({required bool turned, required String text}) =>
    turned || RegExp(r'[\u0600-\u06ff]').hasMatch(text)
        ? TextDirection.rtl
        : TextDirection.ltr;

void _paintText(Canvas canvas, String text, double x, double y, double size,
    LabelDesignElement element, double labelWidth, Offset origin,
    {required double height, double spanLeft = 0, double spanRight = -1}) {
  size = fitTypeSize(text, element, size,
      labelWidth: labelWidth, labelHeight: height);
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'IBM Plex Sans Arabic',
        fontSize: size,
        height: 1.0,
        fontWeight: element.bold ? FontWeight.w700 : FontWeight.w400,
        color: const Color(0xFF000000),
      ),
    ),
    // The turned columns read bottom-to-top, which is the direction this
    // canvas rotation was built for; giving them the script's direction turns
    // the price and the expiry upside down. Only the horizontal line follows
    // its script, so a Latin name is cut at its end with the ellipsis there.
    textDirection: textDirectionFor(turned: element.turned, text: text),
    maxLines: 1,
    // A long name is cut, never allowed to run under the price: the room it
    // has is what the two turned columns leave, exactly like the bar.
    ellipsis: '…',
  )..layout(
      maxWidth: spanRight > spanLeft
          ? spanRight - spanLeft
          : labelWidth);
  if (element.turned) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(-math.pi / 2);
    // The column is centred on the point the file gives across the sticker,
    // and starts there running up it.
    final along = element.align == 1 ? -painter.width / 2 : 0.0;
    painter.paint(canvas, Offset(along, -painter.height / 2));
    canvas.restore();
    return;
  }
  final left = element.align == 1
      ? (spanRight > spanLeft
          ? origin.dx + spanLeft + (spanRight - spanLeft - painter.width) / 2
          : origin.dx + (labelWidth - painter.width) / 2)
      : x;
  // A line the file put close to the bottom edge, and that cannot shrink any
  // further, is lifted until it sits whole inside the sticker. Printing a name
  // with its feet cut off is worse than printing it a millimetre higher.
  // A millimetre and a half of white under the last line, so a line that
  // lands near the edge still sits whole inside the sticker: on his roll the
  // name was printed with its feet on the cut.
  final highest = height - painter.height - 12;
  final bottom = y > highest ? highest : y;
  painter.paint(canvas, Offset(left, bottom < 0 ? 0 : bottom));
}

/// The bar: as wide as its own modules make it, centred on the sticker, at the
/// height the file gives. A code the sticker cannot hold at two dots a module
/// is not drawn as a comb; it is left off, and the caller says so.
Rect _paintBars(Canvas canvas, LabelDesignElement element, LabelValues values,
    double y, double height, double leftEdge, double rightEdge, Offset origin) {
  final code = values.code.trim().isEmpty ? values.barcode : values.code;
  final payload = code.trim().isEmpty ? values.barcode.trim() : code.trim();
  if (payload.isEmpty) return Rect.zero;
  // The fitter reserves the quiet zone itself, so the room it is given is the
  // whole span between the columns, not the span less white again.
  final room = (rightEdge - leftEdge).round();
  // Two dots a module is what reads best, but it is not worth losing the bar
  // over: a 13-digit code between the price and the expiry columns does not
  // fit at two, so it is drawn at one rather than not drawn at all.
  final fit = fitBarcode(payload,
      room: room,
      quiet: 4,
      asked: element.symbology,
      minModule: 1,
      maxModule: 2);
  if (fit == null) return Rect.zero;
  // The bars fill the space between the two turned columns, whatever the
  // module works out to: a code that fits at 112 dots inside 150 dots is
  // drawn across the 150, at 1.34 dots a module, instead of printing small
  // and thin in the middle of the sticker with air on both sides.
  final drawn = (room - 8).clamp(1, room).toDouble();
  final span = rightEdge - leftEdge;
  final left = leftEdge + (span - drawn) / 2;
  final type = switch (fit.symbology) {
    BarcodeSymbology.itf => bc.Barcode.itf(),
    BarcodeSymbology.code128 => bc.Barcode.code128(),
    BarcodeSymbology.ean13 => bc.Barcode.ean13(),
    BarcodeSymbology.code39 => bc.Barcode.code39(),
  };
  final value =
      fit.symbology == BarcodeSymbology.itf && fit.value.length.isOdd
          ? '0${fit.value}'
          : fit.value;
  final Iterable<bc.BarcodeElement> bars;
  try {
    bars = type.make(value, width: drawn, height: height);
  } catch (_) {
    return Rect.zero;
  }
  final ink = Paint()..color = const Color(0xFF000000);
  for (final bar in bars) {
    if (bar is! bc.BarcodeBar || !bar.black) continue;
    canvas.drawRect(
      Rect.fromLTWH(left + bar.left, y + bar.top,
          bar.width <= 0 ? 1 : bar.width, bar.height),
      ink,
    );
  }
  return Rect.fromLTWH(left, y, drawn, height);
}

/// One sticker of the design, drawn as a bitmap the printer can take.
Future<LabelBitmap> renderDesignLabel(LabelDesign design, LabelValues values,
    {bool drawBars = true, bool sample = false}) async {
  final width = design.widthDots;
  final height = design.heightDots;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(
      recorder, Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()));
  canvas.drawRect(
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Paint()..color = const Color(0xFFFFFFFF));
  final band = paintDesignLabel(canvas, design, values,
      drawBars: drawBars, sample: sample);
  return _bitmap(recorder, width, height, band);
}

/// The whole printed page: every sticker of the design's grid, each with its
/// own values, at the margins and gaps the file sets. A sheet design of six
/// columns and sixteen rows comes out as the sheet it describes.
Future<LabelBitmap> renderDesignPage(LabelDesign design, List<LabelValues> values,
    {bool drawBars = true, bool sample = false}) async {
  final width = design.pageWidthDots;
  final height = design.pageHeightDots;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(
      recorder, Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()));
  canvas.drawRect(
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Paint()..color = const Color(0xFFFFFFFF));
  final slots = (design.columns < 1 ? 1 : design.columns) *
      (design.rows < 1 ? 1 : design.rows);
  var band = Rect.zero;
  for (var i = 0; i < slots; i++) {
    final (x, y) = design.slotOrigin(i);
    final sticker = i < values.length
        ? values[i]
        : const LabelValues(pharmacy: '', itemName: '', price: '');
    final rect = paintDesignLabel(
      canvas,
      design,
      sticker,
      drawBars: drawBars,
      origin: Offset(x * kDotsPerCm, y * kDotsPerCm),
      sample: sample,
    );
    if (i == 0) band = rect;
  }
  return _bitmap(recorder, width, height, band);
}

Future<LabelBitmap> _bitmap(
    ui.PictureRecorder recorder, int width, int height, Rect band) async {
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  picture.dispose();
  final rowBytes = (width + 7) ~/ 8;
  final rows = Uint8List(rowBytes * height);
  if (data != null) {
    final pixels = data.buffer.asUint8List();
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final at = (y * width + x) * 4;
        final alpha = pixels[at + 3];
        final luma =
            (pixels[at] * 299 + pixels[at + 1] * 587 + pixels[at + 2] * 114) ~/
                1000;
        if (alpha > 127 && luma < 128) {
          rows[y * rowBytes + (x >> 3)] |= 0x80 >> (x & 7);
        }
      }
    }
  }
  return LabelBitmap(
    width: width,
    height: height,
    rows: rows,
    barcodeLeft: band.isEmpty ? 0 : band.left.round(),
    barcodeTop: band.isEmpty ? 0 : band.top.round(),
    barcodeWidth: band.isEmpty ? 0 : band.width.round(),
    barcodeHeight: band.isEmpty ? 0 : band.height.round(),
  );
}
