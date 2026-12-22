import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'package:barcode/barcode.dart' as bc;

import 'barcode_fit.dart';
import 'label_bitmap.dart';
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
Future<LabelBitmap> renderLabel(
    LabelTemplate template, LabelValues values,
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
  canvas.drawRect(
      Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
      Paint()..color = const Color(0xFFFFFFFF));

  canvas.save();
  canvas.translate(outW / 2, outH / 2);
  canvas.rotate(turn * math.pi / 180);
  canvas.translate(-dotsWide / 2, -dotsHigh / 2);

  final margin = LabelTemplate.marginFor(template.widthMm).toDouble();
  var top = margin;
  var bandTop = 0.0;
  var bandLeft = margin;
  var bandWide = dotsWide - margin * 2;
  var bandHeight = 0;

  if (template.shortRoll) {
    final band = _drawShortRoll(canvas, template, values, dotsWide, dotsHigh,
        drawBars: drawBars, margin: margin);
    bandTop = band.top;
    bandLeft = band.left;
    bandWide = band.width;
    bandHeight = band.height.round();
  }

  for (final field in template.shortRoll ? const <LabelField>[] : template.fields) {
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
    final height =
        template.autoFit ? field.fontSize * 1.15 : painter.height;
    if (top + height > dotsHigh - margin) continue;
    final dx = switch (field.align) {
      LabelAlign.start => dotsWide - margin - painter.width,
      LabelAlign.center => (dotsWide - painter.width) / 2,
      LabelAlign.end => margin,
    };
    painter.paint(canvas, Offset(dx, top));
    top += height + 1;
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
        final luma = (pixels[at] * 299 +
                pixels[at + 1] * 587 +
                pixels[at + 2] * 114) ~/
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
  );
}

/// The sticker he was shown: the item's name across the top, the bar across
/// the full width with white either side, and the code printed under the bar.
/// Nothing turned, nothing split, one label on the paper.
Rect _drawShortRoll(Canvas canvas, LabelTemplate template, LabelValues values,
    int dotsWide, int dotsHigh,
    {required bool drawBars, required double margin}) {
  final wide = dotsWide - margin * 2;
  final band = template.fields
      .where((f) => f.kind == LabelFieldKind.barcode && f.visible)
      .firstOrNull;
  final showCode = band == null ? false : band.showText;
  final nameField = template.fields
      .where((f) => f.kind == LabelFieldKind.itemName && f.visible)
      .firstOrNull;
  final shopField = template.fields
      .where((f) => f.kind == LabelFieldKind.pharmacy && f.visible)
      .firstOrNull;

  // Four bands, top to bottom, the way his own label software lays it out:
  // the pharmacy's name, the item's name, the bar with the digits under it,
  // then the expiry. The two numbers he can set — the item name's size and the
  // bar's height — come from the template, so the picture on the screen and
  // the sticker on the paper are the same sticker.
  final vMargin = 4.0;
  final shopHigh = shopField == null ? 0.0 : 13.0;
  final nameHigh = (nameField?.fontSize ?? 20) * 1.1;
  final codeHigh = showCode ? (dotsHigh * 0.12).roundToDouble() : 0.0;
  final expiryHigh = 13.0;
  final gaps = (shopHigh > 0 ? 1 : 0) + 1 + 1;
  final most = dotsHigh -
      vMargin * 2 -
      shopHigh -
      nameHigh -
      codeHigh -
      expiryHigh -
      gaps;
  final barHigh =
      (band?.height ?? most).clamp(14.0, most < 14 ? 14.0 : most).toDouble();

  void line(String text, double fontSize, double top, double high) {
    if (text.isEmpty) return;
    TextPainter make(double size) => TextPainter(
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
          textAlign: TextAlign.center,
          maxLines: 1,
        )..layout();
    // The line is set as big as its band allows and then narrowed to the
    // sticker: a name cut off with dots is worse than a name a size smaller.
    // It is measured unwrapped first, so a long name is not mistaken for the
    // width of its first word.
    var painter = make(fontSize);
    if (painter.width > wide && painter.width > 0) {
      painter = make(fontSize * wide / painter.width);
    }
    if (painter.height > high && painter.height > 0) {
      painter = make(fontSize * high / painter.height);
    }
    painter.paint(canvas, Offset(margin + (wide - painter.width) / 2, top));
  }

  var top = vMargin;
  if (shopField != null) {
    line(values.pharmacy, shopHigh / 1.15, top, shopHigh);
    top += shopHigh + 1;
  }
  // The item's name in capitals, the way the sticker in his hand reads.
  line(values.itemName.toUpperCase(), nameField?.fontSize ?? 20, top, nameHigh);
  top += nameHigh + 1;

  final field = band ?? const LabelField(kind: LabelFieldKind.barcode);
  // The bar gets the paper, not the text margin: on a 38 mm sticker the code
  // runs almost edge to edge, the way the sticker in his hand does.
  const barMargin = 2.0;
  final barWide = dotsWide - barMargin * 2;
  final choice = values.barChoice(field, room: barWide.round());
  final barTop = top;
  if (drawBars && choice.value.isNotEmpty) {
    _drawBars(canvas, choice.value, field, barMargin, barTop, dotsWide, barHigh,
        allowEan: choice.allowEan, maxModule: template.narrow);
  }
  top += barHigh;

  // The digits under the bar: drawn by us, once, where the picture shows them.
  if (showCode && choice.value.isNotEmpty) {
    line(choice.value, codeHigh / 1.2, top + 1, codeHigh);
  }
  top += codeHigh + 1;

  // The expiry as MM/YY, at the bottom, readable at a glance.
  line(_shortExpiry(values.expiry), expiryHigh / 1.15, top, expiryHigh);

  return Rect.fromLTWH(barMargin, barTop, barWide, barHigh);
}

/// 06/2028 becomes 06/28: the short form his stickers carry.
String _shortExpiry(String expiry) {
  final match = RegExp(r'(\d{1,2})\s*[/\-.]\s*(\d{2,4})').firstMatch(expiry);
  if (match == null) return '';
  final month = match.group(1)!.padLeft(2, '0');
  final year = match.group(2)!;
  return '$month/${year.length == 4 ? year.substring(2) : year}';
}

/// A rectangle from the label's own frame as it lands in the turned bitmap.
/// Draws the bars where the printer would put them, so the picture on the
/// screen is the label on the paper.
void _drawBars(Canvas canvas, String code, LabelField field, double margin,
    double top, int dotsWide, double band,
    {bool allowEan = true, int maxModule = 4}) {
  final width = dotsWide - margin * 2;
  if (width <= 0 || band <= 0) return;
  // The same choice the printer is given: EAN-13 for a real 13-digit code,
  // Code 128 otherwise, so the preview shows the bar that will be printed.
  final fit = fitBarcode(code,
      room: width.round(),
      quiet: field.quietZone,
      asked: field.symbology,
      allowEan: allowEan,
      maxModule: maxModule);
  if (fit == null) return;
  final type = switch (fit.symbology) {
    BarcodeSymbology.code128 => bc.Barcode.code128(),
    BarcodeSymbology.ean13 => bc.Barcode.ean13(),
    BarcodeSymbology.code39 => bc.Barcode.code39(),
  };
  // Drawn at the width it will really print at, not stretched across the band:
  // the picture must show a bar that leaves white either side of it.
  final drawn = fit.dots.toDouble();
  final left = margin + ((width - drawn) / 2).clamp(0.0, width);
  final Iterable<bc.BarcodeElement> bars;
  try {
    bars = type.make(fit.value, width: drawn, height: band);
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
