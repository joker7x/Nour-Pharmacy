import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/barcode_fit.dart';
import 'package:pharmacy_app/data/label_bitmap.dart';
import 'package:pharmacy_app/data/label_png.dart';
import 'package:pharmacy_app/data/label_template.dart';

/// zebra2.fld with the symbol at its natural width: every element at its own
/// x and y in centimetres, the bar centred in the design's 2.8 cm box at the
/// widest whole module that fits, 79.92 dots a centimetre on a 203 dpi head.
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

const Map<String, String> eanL = {
  '0': '0001101',
  '1': '0011001',
  '2': '0010011',
  '3': '0111101',
  '4': '0100011',
  '5': '0110001',
  '6': '0101111',
  '7': '0111011',
  '8': '0110111',
  '9': '0001011',
};
const Map<String, String> eanG = {
  '0': '0100111',
  '1': '0110011',
  '2': '0011011',
  '3': '0100001',
  '4': '0011101',
  '5': '0111001',
  '6': '0000101',
  '7': '0010001',
  '8': '0001001',
  '9': '0010111',
};
const Map<String, String> eanR = {
  '0': '1110010',
  '1': '1100110',
  '2': '1101100',
  '3': '1000010',
  '4': '1011100',
  '5': '1001110',
  '6': '1010000',
  '7': '1000100',
  '8': '1001000',
  '9': '1110100',
};
const List<String> eanParity = [
  'LLLLLL',
  'LLGLGG',
  'LLGGLG',
  'LLGGGL',
  'LGLLGG',
  'LGGLLG',
  'LGGGLL',
  'LGLGLG',
  'LGLGGL',
  'LGGLGL',
];

List<bool> itfBars(String value) {
  final digits = value.length.isOdd ? '0$value' : value;
  final bits = <bool>[];
  void element(bool bar, bool wide) {
    for (var i = 0; i < (wide ? 3 : 1); i++) {
      bits.add(bar);
    }
  }

  for (var i = 0; i < 4; i++) {
    element(i.isEven, false);
  }
  for (var i = 0; i < digits.length; i += 2) {
    final bars = itf[digits[i]]!;
    final spaces = itf[digits[i + 1]]!;
    for (var k = 0; k < 5; k++) {
      element(true, bars[k] == 'W');
      element(false, spaces[k] == 'W');
    }
  }
  element(true, true);
  element(false, false);
  element(true, false);
  return bits;
}

List<bool> ean13Bars(String value) {
  final d = value.split('');
  final parity = eanParity[int.parse(d[0])];
  final out = <bool>[];
  void bits(String s) {
    for (final c in s.split('')) {
      out.add(c == '1');
    }
  }

  bits('101');
  for (var i = 0; i < 6; i++) {
    final digit = d[i + 1];
    bits(parity[i] == 'L' ? eanL[digit]! : eanG[digit]!);
  }
  bits('01010');
  for (var i = 0; i < 6; i++) {
    bits(eanR[d[i + 7]]!);
  }
  bits('101');
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  Future<void> render(String code, String out) async {
    const w = 304;
    const h = 100;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawRect(
        Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
        ui.Paint()..color = const ui.Color(0xFFFFFFFF));

    void text(String s, double x, double y, double size,
        {bool bold = true, bool turn = false, bool centre = false}) {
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
      final dx = centre ? (w - painter.width) / 2 : x;
      canvas.translate(dx, y);
      if (turn) {
        canvas.rotate(-math.pi / 2);
        painter.paint(canvas, Offset(0, -painter.height));
      } else {
        painter.paint(canvas, Offset.zero);
      }
      canvas.restore();
    }

    // The design's box for the bar, less four dots of clear white either side
    // of the turned columns: the price's box runs up to x 3.3 cm and the
    // expiry's starts at x 0.4 cm.
    final priceBoxLeft = cm(3.3) - pt(6) * 1.2;
    final expiryBoxRight = cm(0.4);
    final boxLeft = expiryBoxRight + 4;
    final boxWide = priceBoxLeft - boxLeft;
    final fit = fitBarcode(code,
        room: boxWide.round(),
        quiet: 7,
        asked: BarcodeSymbology.itf,
        minModule: 2);
    final bits = fit == null
        ? const <bool>[]
        : (fit.symbology == BarcodeSymbology.ean13
            ? ean13Bars(code)
            : itfBars(code));
    final step = bits.isEmpty ? 0.0 : fit!.module.toDouble();
    final barWide = bits.length * step;
    final barLeft = boxLeft + (boxWide - barWide) / 2;
    final barTop = cm(0.355);
    final barHigh = pt(12);

    // 2 · pharmacy name · centred · y 0.04 cm · 8 pt
    text('صيدلية الزين الجديدة', 0, cm(0.04), pt(8), centre: true);
    // 1 · the bar · centred in the 2.8 cm box
    final rects = <(int, int)>[];
    for (var i = 0; i < bits.length; i++) {
      if (!bits[i]) continue;
      rects.add(((barLeft + i * step).round(), (barLeft + (i + 1) * step).round()));
    }
    // 0 · item name · centred · y 1 cm · 5.8 pt
    text('AVETRIX 100GM GEL', 0, cm(1), pt(5.8), centre: true);
    // 5 · expiry · x 0.4 · y 0.9 · 6 pt · turned
    text('09-29', cm(0.4), cm(0.9), pt(6), turn: true);
    // 3 · price · x 3.3 · y 0.9 · 6 pt · turned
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
    final top = barTop.round();
    final high = barHigh.round();
    for (var y = top; y < top + high; y++) {
      for (final (l, r) in rects) {
        for (var x = l; x < r; x++) {
          if (x < 0 || x >= w) continue;
          rows[y * rowBytes + (x >> 3)] |= 0x80 >> (x & 7);
        }
      }
    }
    File(out).writeAsBytesSync(await dotsToPng(
        LabelBitmap(width: w, height: h, rows: rows, rotation: 0)));
    // ignore: avoid_print
    print('PROOF $code ${fit?.symbology.name} modules=${bits.length} '
        'module=${fit?.module} bars=${barLeft.round()}..${(barLeft + barWide).round() - 1} '
        'top=$top high=$high');
  }

  test('AVETRIX, EAN-13 at its natural width', () async {
    await render('6224000437435', '/tmp/proof-avetrix.png');
  });

  test('his ten-digit code, I2of5 at its natural width', () async {
    await render('6666660905', '/tmp/proof-ten.png');
  });
}
