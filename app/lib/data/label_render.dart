import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'package:barcode/barcode.dart' as bc;

import 'barcode_fit.dart';
import 'label_bitmap.dart';
import 'label_design_render.dart';
import 'label_template.dart';

/// Draws a label from the template he built, at the printer's own resolution.
///
/// This is the one place a label is turned into dots. The preview on his screen
/// and the bytes that go down the cable both come from here, which is the only
/// way what he sees can be what comes out.
///
/// The barcode is not drawn: it is left as a blank band and the printer draws
/// the bars itself, because a scanner reads the printer's bars far better than
/// a phone's. The band is recorded on the result in the dots of the finished
/// bitmap, together with the way the bars have to run, so the job can put the
/// printer's own BARCODE command in the right place at any quarter turn.
/// [drawBars] paints the barcode into the picture itself, so a preview shows
/// the label he is about to print. The printer's own job leaves it off and lets
/// the printer draw the bars, which scan better than a phone's dots: the band
/// and its position are the same either way.
Future<LabelBitmap> renderLabel(LabelTemplate template, LabelValues values,
    {bool drawBars = false}) async {
  // The label lays itself out on the paper first: the preview, the PNG and the
  // printer's bytes all come through here, so all three are the same label.
  template = template.autoFitLayout();
  final dotsWide = template.widthMm * 8;
  final dotsHigh = (template.heightMm * 8).round();
  // A quarter turn only makes sense on square paper. On a strip label a turned
  // image is taller than the label, so the printer runs it across the gap and
  // the whole label comes out sideways. Straight is the only honest print on a
  // 38 x 12.5 roll, whatever the device setting says.
  var turn = ((template.rotation % 360) + 360) % 360;
  if (turn != 0 && template.widthMm != template.heightMm) turn = 0;
  final sideways = turn == 90 || turn == 270;
  final outW = sideways ? dotsHigh : dotsWide;
  final outH = sideways ? dotsWide : dotsHigh;

  final recorder = ui.PictureRecorder();
  final canvas =
      Canvas(recorder, Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()));
  canvas.drawRect(Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
      Paint()..color = const Color(0xFFFFFFFF));

  canvas.save();
  canvas.translate(outW / 2, outH / 2);
  canvas.rotate(turn * math.pi / 180);
  canvas.translate(-dotsWide / 2, -dotsHigh / 2);

  // Where each field landed, so the editor can put a handle on the field he
  // means. Indexed like template.fields; an empty rect is a field not drawn.
  final boxes = List<Rect>.filled(template.fields.length, Rect.zero);
  int indexOf(LabelField field) => template.fields.indexOf(field);
  final margin = LabelTemplate.marginFor(template.widthMm).toDouble();
  var top = margin;
  var bandTop = 0.0;
  var bandLeft = margin;
  var bandWide = dotsWide - margin * 2;
  var bandHeight = 0;

  // A label that came from his own design file is drawn from that file, line
  // by line, where the file puts each one. Nothing in this app lays it out.
  if (template.design != null) {
    final rect =
        paintDesignLabel(canvas, template.design!, values, drawBars: drawBars);
    if (!rect.isEmpty) {
      bandTop = rect.top;
      bandLeft = rect.left;
      bandWide = rect.width;
      bandHeight = rect.height.round();
    }
  }

  if (template.design == null && template.shortRoll) {
    final band = _drawShortRoll(canvas, template, values, dotsWide, dotsHigh,
        drawBars: drawBars, margin: margin, boxes: boxes, indexOf: indexOf);
    bandTop = band.top;
    bandLeft = band.left;
    bandWide = band.width;
    bandHeight = band.height.round();
  }

  for (final field in template.shortRoll || template.design != null
      ? const <LabelField>[]
      : template.fields) {
    if (!field.visible) continue;
    if (field.kind == LabelFieldKind.barcode) {
      final band = field.height.toDouble();
      final choice =
          values.barChoice(field, room: (dotsWide - margin * 2).round());
      final code = choice.value;
      // The bar goes on the label whatever the lines above it did: a run of
      // labels where the last one came out without its bar is worse than one
      // line losing a letter.
      final at = top + band > dotsHigh - margin
          ? (dotsHigh - margin - band).clamp(0.0, dotsHigh).toDouble()
          : top;
      bandTop = at;
      bandHeight = field.height;
      top = at + band;
      if (drawBars && code.isNotEmpty) {
        _drawBars(canvas, code, field, margin, at, dotsWide, band,
            allowEan: choice.allowEan);
      }
      continue;
    }
    final text = values.forField(field);
    if (text.isEmpty) continue;
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'IBM Plex Sans Arabic',
          fontSize: field.fontSize,
          height: 1.15,
          fontWeight: field.kind == LabelFieldKind.itemName ||
                  field.kind == LabelFieldKind.price
              ? FontWeight.w700
              : FontWeight.w600,
          color: const Color(0xFF000000),
        ),
      ),
      textDirection: TextDirection.rtl,
      textAlign: switch (field.align) {
        LabelAlign.start => TextAlign.right,
        LabelAlign.center => TextAlign.center,
        LabelAlign.end => TextAlign.left,
      },
      maxLines: field.kind == LabelFieldKind.itemName ? 2 : 1,
      ellipsis: '…',
    )..layout(maxWidth: dotsWide - margin * 2);
    // A line that lays itself out gets the room it was given, not the room its
    // letters happened to take: that is what keeps the block filling the paper
    // instead of leaving a band of nothing under the last line.
    final height = template.autoFit ? field.fontSize * 1.15 : painter.height;
    if (top + height > dotsHigh - margin) continue;
    final dx = switch (field.align) {
      LabelAlign.start => dotsWide - margin - painter.width,
      LabelAlign.center => (dotsWide - painter.width) / 2,
      LabelAlign.end => margin,
    };
    painter.paint(canvas, Offset(dx, top));
    top += height + 1;
  }
  // Anything he placed that the layout above did not draw: a field he added
  // himself, or a second copy of one that is already there. It goes at his
  // dot, inside the sticker, in its own size.
  if (template.design == null) {
    for (var i = 0; i < template.fields.length; i++) {
      final field = template.fields[i];
      if (!field.placed || !field.visible) continue;
      if (i < boxes.length && !boxes[i].isEmpty) continue;
      final text = values.forField(field);
      if (text.isEmpty) continue;
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'IBM Plex Sans Arabic',
            fontSize: field.fontSize,
            height: 1.15,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF000000),
          ),
        ),
        textDirection: TextDirection.rtl,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: dotsWide - field.x!.toDouble());
      var dx = field.x!.toDouble();
      var dy = field.y!.toDouble();
      if (dx + painter.width > dotsWide) dx = dotsWide - painter.width;
      if (dy + painter.height > dotsHigh) dy = dotsHigh - painter.height;
      if (dx < 0) dx = 0;
      if (dy < 0) dy = 0;
      painter.paint(canvas, Offset(dx, dy));
      boxes[i] = Rect.fromLTWH(dx, dy, painter.width, painter.height);
    }
  }

  canvas.restore();

  final picture = recorder.endRecording();
  final image = await picture.toImage(outW, outH);
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  picture.dispose();

  final rowBytes = outW ~/ 8;
  final rows = Uint8List(rowBytes * outH);
  if (data != null) {
    final pixels = data.buffer.asUint8List();
    for (var y = 0; y < outH; y++) {
      for (var x = 0; x < outW; x++) {
        final at = (y * outW + x) * 4;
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

  // The band as it sits in the finished bitmap. It was laid out in the label's
  // own frame, where the bars run across the width; the quarter turn takes it
  // with it, and the bars turn with it too.
  final band = _turnRect(
    left: bandLeft,
    top: bandTop,
    width: bandWide,
    height: bandHeight.toDouble(),
    turn: turn,
    dotsWide: dotsWide,
    dotsHigh: dotsHigh,
  );

  return LabelBitmap(
    width: outW,
    height: outH,
    rows: rows,
    rotation: turn,
    barcodeLeft: bandHeight > 0 ? band.$1.round() : 0,
    barcodeTop: bandHeight > 0 ? band.$2.round() : 0,
    barcodeWidth: bandHeight > 0 ? band.$3.round() : 0,
    barcodeHeight: bandHeight > 0 ? band.$4.round() : 0,
    barcodeRotation: bandHeight > 0 ? turn : 0,
    boxes: boxes,
  );
}

/// One printed page: the same sticker drawn [LabelTemplate.perPage] times,
/// stacked with no gap, because the printer feeds a whole page per job and
/// anything less leaves the rest of the page blank.
Future<LabelBitmap> renderPage(
    LabelTemplate template, List<LabelValues> stickers,
    {bool drawBars = false}) async {
  final count = template.perPage < 1 ? 1 : template.perPage;
  final drawn = <LabelBitmap>[];
  for (var i = 0; i < count; i++) {
    // In order, one sticker per item. A page with only one item leaves the
    // second half empty: repeating the same item wastes a label, and he prints
    // labels in queues, not one at a time.
    final values = i < stickers.length
        ? stickers[i]
        : const LabelValues(pharmacy: '', itemName: '', price: '');
    drawn.add(await renderLabel(template, values, drawBars: drawBars));
  }
  if (drawn.length == 1) return drawn.first;
  final first = drawn.first;
  final height = drawn.fold<int>(0, (sum, label) => sum + label.height);
  final rows = Uint8List(first.rowBytes * height);
  var at = 0;
  for (final label in drawn) {
    rows.setRange(at, at + label.rows.length, label.rows);
    at += label.rows.length;
  }
  return LabelBitmap(
    width: first.width,
    height: height,
    rows: rows,
    rotation: first.rotation,
    barcodeLeft: first.barcodeLeft,
    barcodeTop: first.barcodeTop,
    barcodeWidth: first.barcodeWidth,
    barcodeHeight: first.barcodeHeight,
    barcodeRotation: first.barcodeRotation,
    boxes: first.boxes,
  );
}

/// The sticker he was shown: the item's name across the top, the bar across
/// the full width with white either side, and the code printed under the bar.
/// Nothing turned, nothing split, one label on the paper.
Rect _drawShortRoll(Canvas canvas, LabelTemplate template, LabelValues values,
    int dotsWide, int dotsHigh,
    {required bool drawBars,
    required double margin,
    List<Rect>? boxes,
    int Function(LabelField field)? indexOf}) {
  final band = template.fields
      .where((f) => f.kind == LabelFieldKind.barcode && f.visible)
      .firstOrNull;
  final showCode = band == null ? false : band.showText;
  final shopField = template.fields
      .where((f) => f.kind == LabelFieldKind.pharmacy && f.visible)
      .firstOrNull;
  final nameField = template.fields
      .where((f) => f.kind == LabelFieldKind.itemName && f.visible)
      .firstOrNull;
  final priceField = template.fields
      .where((f) => f.kind == LabelFieldKind.price && f.visible)
      .firstOrNull;
  final expiryField = template.fields
      .where((f) => f.kind == LabelFieldKind.expiry && f.visible)
      .firstOrNull;

  void at(String text, double x, double y, double size,
      {double? widest, LabelField? field}) {
    if (text.isEmpty) return;
    TextPainter make(double fontSize) => TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
                fontFamily: 'IBM Plex Sans Arabic',
                fontSize: fontSize,
                height: 1.1,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF000000)),
          ),
          textDirection: TextDirection.rtl,
          maxLines: 1,
        )..layout();
    var painter = make(size);
    // Nothing this layout draws may leave the sticker: a line the file put on
    // the bottom edge is lifted until it sits whole inside, exactly as the
    // design path does.
    double clampY(double y) {
      final highest = dotsHigh - painter.height - 1;
      return y > highest ? (highest < 0 ? 0 : highest) : y;
    }

    final room = widest ?? dotsWide - x - 2;
    // Shrink to fit, but only so far: a name shrunk to a third of its size is
    // a smudge on paper. Below the floor the line is cut with an ellipsis
    // instead, so it prints what fits and stops rather than spilling over the
    // bar underneath.
    final floor = size * 0.62;
    if (painter.width > room && painter.width > 0) {
      final fitted = size * room / painter.width;
      painter = make(fitted < floor ? floor : fitted);
    }
    // A name longer than its row is cut with an ellipsis, never allowed to
    // grow into the bar underneath it.
    if (painter.width > room) {
      painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
              fontFamily: 'IBM Plex Sans Arabic',
              fontSize: size * room / painter.width,
              height: 1.1,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF000000)),
        ),
        textDirection: TextDirection.rtl,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: room);
    }
    final dy = clampY(y);
    painter.paint(canvas, Offset(x, dy));
    if (field != null && boxes != null && indexOf != null) {
      boxes[indexOf(field)] =
          Rect.fromLTWH(x, dy, painter.width, painter.height);
    }
  }

  double textWidth(String text, double size) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
            fontFamily: 'IBM Plex Sans Arabic',
            fontSize: size,
            height: 1.1,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF000000)),
      ),
      textDirection: TextDirection.rtl,
      maxLines: 1,
    )..layout();
    return painter.width;
  }

  // Auto-layout, the way his own label software behaves: the bar takes its
  // widest whole-dot width first, and the words take what is left around it.
  /// A line turned a quarter turn, running up the label from [x], [y].
  void turned(String text, double x, double y, double size,
      {LabelField? field}) {
    if (text.isEmpty) return;
    TextPainter make(double fontSize) => TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
                fontFamily: 'IBM Plex Sans Arabic',
                fontSize: fontSize,
                height: 1.1,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF000000)),
          ),
          textDirection: TextDirection.rtl,
          maxLines: 1,
        )..layout();
    var painter = make(size);
    if (painter.width > y && painter.width > 0) {
      painter = make(size * y / painter.width);
    }
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(-math.pi / 2);
    painter.paint(canvas, Offset(0, -painter.height / 2));
    canvas.restore();
    if (field != null && boxes != null && indexOf != null) {
      // A line turned a quarter turn occupies its height across and its width
      // up the label, running up from the point it was drawn at.
      boxes[indexOf(field)] = Rect.fromLTWH(x - painter.height,
          y - painter.width / 2, painter.height, painter.width);
    }
  }

  // His own template's arrangement, which is what his label software prints:
  // the price turned up the right edge, the expiry turned up the left edge,
  // each in its own narrow column, the bar alone between them, the digits
  // under the bar, the pharmacy's name on the top row and the item's name on
  // the bottom row. Every gap is measured in dots and taken out of the bar's
  // height before anything is drawn, so no row can reach the bar.
  const edge = 2.0;
  const gapRow = 3.0; // pure white between the top row and the bar
  const gapUnder = 2.0; // white under the bar and under the digits

  final topSize = shopField?.fontSize ?? 11;
  final bottomSize = nameField?.fontSize ?? 9;
  final digitsHigh = showCode ? 11.0 : 0.0;

  final priceText = values.price.replaceAll(RegExp(r'[^0-9.]'), '');
  final expiryText = _shortExpiry(values.expiry);
  final priceSize = priceField?.fontSize ?? topSize;
  final expirySize = expiryField?.fontSize ?? bottomSize;
  // A turned column is as wide as its line is tall.
  final leftColumn = expiryField == null ? 0.0 : expirySize * 1.1 + 2;
  final rightColumn = priceField == null ? 0.0 : priceSize * 1.1 + 2;
  // A field he dragged sits where he put it, clamped so no part of it can be
  // dragged off the sticker. A field he never touched keeps the dot it has
  // always had, so a sticker saved before dragging existed does not move.
  double placedX(LabelField? field, double fallback) =>
      field?.x?.toDouble() ?? fallback;
  double placedY(LabelField? field, double fallback, double height) {
    final y = field?.y?.toDouble();
    if (y == null) return fallback;
    final highest = dotsHigh - height;
    return y.clamp(0.0, highest < 0 ? 0.0 : highest);
  }

  // A turned line runs up the label from its y, so its room is the distance
  // to the top edge. Dragging one too high would shrink it to a smudge, so it
  // is stopped where its own length still fits - the handle shows the same
  // place the paper will.
  double placedTurnedY(
      LabelField? field, String text, double size, double fallback) {
    final y = field?.y?.toDouble();
    if (y == null) return fallback;
    final need = textWidth(text, size) + 2;
    final highest = dotsHigh - need;
    return y.clamp(need, highest < need ? need : highest);
  }

  final barLeft = placedX(band, edge + leftColumn);
  final barWide = dotsWide - edge * 2 - leftColumn - rightColumn;

  const topY = 2.0;
  final barTop = placedY(
      band, topY + topSize * 1.1 + gapRow, (band?.height ?? 0).toDouble());
  final bottomY = dotsHigh - bottomSize * 1.1 - 2;
  final digitsY = bottomY - gapUnder - digitsHigh;
  final barHigh = math.max(8.0, digitsY - gapUnder - barTop);

  final field = band ?? const LabelField(kind: LabelFieldKind.barcode);
  final choice = values.barChoice(field, room: barWide.round());

  // The pharmacy's name across the top row: it shrinks to fit and is cut with
  // an ellipsis, so a longer name can never reach the bars.
  if (shopField != null) {
    at(values.pharmacy, placedX(shopField, edge),
        placedY(shopField, topY, topSize * 1.2), topSize,
        widest: dotsWide - edge * 2, field: shopField);
  }

  // The price and the expiry, each turned up its own edge.
  if (priceField != null && priceText.isNotEmpty) {
    turned(priceText, placedX(priceField, dotsWide - edge - priceSize * 0.55),
        placedTurnedY(priceField, priceText, priceSize, bottomY - 1), priceSize,
        field: priceField);
  }
  if (expiryField != null && expiryText.isNotEmpty) {
    turned(
        expiryText,
        placedX(expiryField, edge + expirySize * 0.55),
        placedTurnedY(expiryField, expiryText, expirySize, bottomY - 1),
        expirySize,
        field: expiryField);
  }

  // The bar alone in the middle column, centred with its own white either side.
  if (drawBars && choice.value.isNotEmpty) {
    _drawBars(canvas, choice.value, field, barLeft, barTop,
        (barLeft * 2 + barWide).round(), barHigh,
        allowEan: true, maxModule: template.narrow, minModule: 1);
  }
  if (showCode && choice.value.isNotEmpty) {
    final wide = textWidth(choice.value, 11);
    at(choice.value, barLeft + math.max(0, (barWide - wide) / 2), digitsY, 11);
  }

  // The item's name under the bar, inside the sticker and lined up with the
  // bar's own left edge: it used to sit flush on the bottom edge with its feet
  // cut off, hanging outside the sticker beside the price and the expiry.
  if (nameField != null) {
    at(values.itemName.toUpperCase(), placedX(nameField, barLeft),
        placedY(nameField, bottomY, bottomSize * 1.2), bottomSize,
        widest: barWide, field: nameField);
  }

  return Rect.fromLTWH(barLeft, barTop, barWide, barHigh);
}

/// 06/2028 becomes 06/28: the short form his stickers carry.
String _shortExpiry(String expiry) {
  final match = RegExp(r'(\d{1,2})\s*[/\-.]\s*(\d{2,4})').firstMatch(expiry);
  if (match == null) return '';
  final month = match.group(1)!.padLeft(2, '0');
  final year = match.group(2)!;
  return '$month-${year.length == 4 ? year.substring(2) : year}';
}

/// A rectangle from the label's own frame as it lands in the turned bitmap.
/// Draws the bars where the printer would put them, so the picture on the
/// screen is the label on the paper.
void _drawBars(Canvas canvas, String code, LabelField field, double margin,
    double top, int dotsWide, double band,
    {bool allowEan = true, int maxModule = 4, int minModule = 2}) {
  final width = dotsWide - margin * 2;
  if (width <= 0 || band <= 0) return;
  // The same choice the printer is given: EAN-13 for a real 13-digit code,
  // Code 128 otherwise, so the preview shows the bar that will be printed.
  final fit = fitBarcode(code,
      room: width.round(),
      quiet: field.quietZone,
      asked: field.symbology,
      allowEan: allowEan,
      maxModule: maxModule,
      minModule: minModule);
  if (fit == null) return;
  final type = switch (fit.symbology) {
    BarcodeSymbology.itf => bc.Barcode.itf(),
    BarcodeSymbology.code128 => bc.Barcode.code128(),
    BarcodeSymbology.ean13 => bc.Barcode.ean13(),
    BarcodeSymbology.code39 => bc.Barcode.code39(),
  };
  // Interleaved 2 of 5 needs its digits in pairs: an odd count gets a leading
  // zero, the way his own label software does it.
  final value = fit.symbology == BarcodeSymbology.itf && fit.value.length.isOdd
      ? '0${fit.value}'
      : fit.value;
  // Drawn at the width it will really print at, not stretched across the band:
  // the picture must show a bar that leaves white either side of it.
  final drawn = fit.dots.toDouble();
  final left = margin + ((width - drawn) / 2).clamp(0.0, width);
  final Iterable<bc.BarcodeElement> bars;
  try {
    bars = type.make(value, width: drawn, height: band);
  } catch (_) {
    return;
  }
  final ink = Paint()..color = const Color(0xFF000000);
  for (final element in bars) {
    if (element is! bc.BarcodeBar || !element.black) continue;
    canvas.drawRect(
      Rect.fromLTWH(left + element.left, top + element.top,
          element.width <= 0 ? 1 : element.width, element.height),
      ink,
    );
  }
}

(int, int, int, int) _turnRect({
  required double left,
  required double top,
  required double width,
  required double height,
  required int turn,
  required int dotsWide,
  required int dotsHigh,
}) {
  switch (turn) {
    case 90:
      return (
        (dotsHigh - top - height).round(),
        left.round(),
        height.round(),
        width.round(),
      );
    case 180:
      return (
        left.round(),
        (dotsHigh - top - height).round(),
        width.round(),
        height.round(),
      );
    case 270:
      return (
        top.round(),
        (dotsWide - left - width).round(),
        height.round(),
        width.round(),
      );
    default:
      return (left.round(), top.round(), width.round(), height.round());
  }
}

/// The label as it was drawn before he had a template: the same five lines in
/// the same order, so every existing call site keeps working through the one
/// renderer.
Future<LabelBitmap> labelDots({
  required String pharmacy,
  required String name,
  required String price,
  String expiry = '',
  int rotation = 0,
  bool square = false,
}) =>
    renderLabel(
      LabelTemplate(
        name: 'ليبل',
        rotation: rotation,
        heightMm: square ? 38 : 25,
      ),
      LabelValues(
        pharmacy: pharmacy,
        itemName: name,
        price: price,
        expiry: expiry,
      ),
    );
