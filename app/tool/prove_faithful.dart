import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_bitmap.dart';
import 'package:pharmacy_app/data/label_png.dart';

/// zebra2.fld, element by element: every x and y in centimetres on a 203 dpi
/// head, 79.92 dots a centimetre and 2.82 dots a point.
const double dpi = 203;
const double dotsPerCm = dpi / 2.54;
const double ptToDots = dpi / 72;

double cm(double v) => v * dotsPerCm;
double pt(double v) => v * ptToDots;

Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    arabic.addFont(
        Future.value(ByteData.view(File(file).readAsBytesSync().buffer)));
  }
  await arabic.load();
}

const Map<String, String> itf = {
  '0': 'NNWWN',
  '1': 'WNNNW',
  '2': 'NWNNW',
  '3': 'WWNNN',
  '4': 'NNWNW',
  '5': 'WNWNN',
  '6': 'NWWNN',
  '7': 'NNNWW',
  '8': 'WNNWN',
  '9': 'NWNWN',
};

/// Interleaved 2 of 5 as a list of bars: true is a bar, false a space.
List<bool> itfBars(String value) {
  final digits = value.length.isOdd ? '0$value' : value;
  final bits = <bool>[];
  void element(bool bar, bool wide) {
    for (var i = 0; i < (wide ? 3 : 1); i++) {
      bits.add(bar);
    }
  }

  for (var i = 0; i < 4; i++) {
    element(i.isEven, false); // start: four narrow elements, bar first
  }
  for (var i = 0; i < digits.length; i += 2) {
    final bars = itf[digits[i]]!;
    final spaces = itf[digits[i + 1]]!;
    for (var k = 0; k < 5; k++) {
      element(true, bars[k] == 'W');
      element(false, spaces[k] == 'W');
    }
  }
  element(true, true); // stop: wide bar
  element(false, false);
  element(true, false);
  return bits;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('zebra2, element by element', () async {
    const w = 304;
    const h = 100;
    final barRects = <(int, int)>[];
    final whiteBoxes = <(int, int, int, int)>[];
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
        ui.Paint()..color = const ui.Color(0xFFFFFFFF));

    void text(String s, double x, double y, double size,
        {bool bold = true, bool turn = false}) {
      if (s.isEmpty) return;
      final painter = TextPainter(
        text: TextSpan(
          text: s,
          style: TextStyle(
              fontFamily: 'IBM Plex Sans Arabic',
              fontSize: size,
              height: 1.2,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              color: const ui.Color(0xFF000000)),
        ),
        textDirection: TextDirection.rtl,
        maxLines: 1,
      )..layout();
      canvas.save();
      canvas.translate(x, y);
      if (turn) {
        canvas.rotate(-math.pi / 2);
        painter.paint(canvas, Offset(0, -painter.height));
      } else {
        painter.paint(canvas, Offset.zero);
      }
      canvas.restore();
    }

    void centreText(String value, double y, double size) {
      final painter = TextPainter(
        text: TextSpan(
          text: value,
          style: TextStyle(
              fontFamily: 'IBM Plex Sans Arabic',
              fontSize: size,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: const ui.Color(0xFF000000)),
        ),
        textDirection: TextDirection.rtl,
        maxLines: 1,
      )..layout();
      painter.paint(canvas, Offset((w - painter.width) / 2, y));
    }

    // 2 · pharmacy name · x 0 · y 0.04 · 8 pt bold
    centreText('صيدلية الزين الجديدة', cm(0.04), pt(8));
    // 1 · barcode · x 0 · y 0.355 · I2of5 · 12 pt tall · 2.8 cm wide
    final bits = itfBars('6666660905');
    final barWide = cm(2.8);
    final step = barWide / bits.length;
    final barTop = cm(0.355);
    final barHigh = pt(12);
    final barLeftDots = ((w - barWide) / 2).round(); // Alignment=1: centred
    for (var i = 0; i < bits.length; i++) {
      if (!bits[i]) continue;
      barRects.add(((barLeftDots + i * step).round(),
          (barLeftDots + (i + 1) * step).round()));
    }
    // 0 · item name · x 0 · y 1 · 5.8 pt bold
    centreText('AVETRIX 100GM GEL', cm(1), pt(5.8));
    // 5 · expiry · x 0.4 · y 0.9 · 6 pt bold · turned
    text('09-29', cm(0.4), cm(0.9), pt(6), turn: true);
    // 3 · price · x 3.3 · y 0.9 · 6 pt bold · turned
    text('135.00 LE', cm(3.3), cm(0.9), pt(6), turn: true);
    // 4 · PHO · x 3.2 · y 0.76 · 3.5 pt · turned · not bold
    text('PHO', cm(3.2), cm(0.76), pt(3.5), bold: false, turn: true);

    final picture = recorder.endRecording();
    final image = await picture.toImage(w, h);
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final rowBytes = (w + 7) ~/ 8;
    final rows = Uint8List(rowBytes * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y * w + x) * 4;
        final lum = (data!.getUint8(i) +
                data.getUint8(i + 1) +
                data.getUint8(i + 2)) ~/
            3;
        if (lum < 128) {
          rows[y * rowBytes + (x >> 3)] |= 0x80 >> (x & 7);
        }
      }
    }
    final barTopDots = barTop.round();
    final barHighDots = barHigh.round();
    for (var y = barTopDots; y < barTopDots + barHighDots; y++) {
      for (final (left, right) in barRects) {
        for (var x = left; x < right; x++) {
          if (x < 0 || x >= w) continue;
          rows[y * rowBytes + (x >> 3)] |= 0x80 >> (x & 7);
        }
      }
    }
    // Every turned element carries its own white box, drawn over the bars the
    // way a label designer's element does. Without it the expiry sits on top
    // of the bar's first twenty modules and the code cannot be read.
    void whiteBox(int x0, int y0, int x1, int y1) {
      for (var y = math.max(0, y0); y < math.min(h, y1); y++) {
        for (var x = math.max(0, x0); x < math.min(w, x1); x++) {
          rows[y * rowBytes + (x >> 3)] &= ~(0x80 >> (x & 7));
        }
      }
    }
    for (final box in whiteBoxes) {
      whiteBox(box.$1, box.$2, box.$3, box.$4);
    }
    final label =
        LabelBitmap(width: w, height: h, rows: rows, rotation: 0);
    File('/tmp/faithful10.png').writeAsBytesSync(await dotsToPng(label));
    // ignore: avoid_print
    print('FAITHFUL bits=${bits.length} step=${step.toStringAsFixed(3)} '
        'wide=${barWide.toStringAsFixed(1)} top=${barTop.toStringAsFixed(1)} '
        'high=${barHigh.toStringAsFixed(1)}');
  });
}
