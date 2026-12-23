import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_bitmap.dart';
import 'package:pharmacy_app/data/label_design.dart';
import 'package:pharmacy_app/data/label_design_render.dart';
import 'package:pharmacy_app/data/label_png.dart';
import 'package:pharmacy_app/data/label_template.dart';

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

List<List<bool>> grid(LabelBitmap label) {
  final out = <List<bool>>[];
  for (var y = 0; y < label.height; y++) {
    final row = <bool>[];
    for (var x = 0; x < label.width; x++) {
      final bit = (label.rows[y * label.rowBytes + (x >> 3)] & (0x80 >> (x & 7))) != 0;
      row.add(bit);
    }
    out.add(row);
  }
  return out;
}

void report(String tag, LabelBitmap label, {required int priceFrom}) {
  final g = grid(label);
  var minR = 999, maxR = -1, minC = 999, maxC = -1;
  for (var y = 0; y < label.height; y++) {
    for (var x = priceFrom; x < label.width; x++) {
      if (g[y][x]) {
        if (y < minR) minR = y;
        if (y > maxR) maxR = y;
        if (x < minC) minC = x;
        if (x > maxC) maxC = x;
      }
    }
  }
  print('$tag price rows $minR-$maxR cols $minC-$maxC');
  // the item name band: below the bar, full width
  var nr = 999, xr = -1, nc = 999, xc = -1;
  for (var y = 78; y < label.height; y++) {
    for (var x = 0; x < label.width; x++) {
      if (g[y][x]) {
        if (y < nr) nr = y;
        if (y > xr) xr = y;
        if (x < nc) nc = x;
        if (x > xc) xc = x;
      }
    }
  }
  print('$tag name rows $nr-$xr cols $nc-$xc');
  var edge = 0;
  for (var x = 0; x < label.width; x++) {
    if (g[0][x]) edge++;
    if (g[label.height - 1][x]) edge++;
  }
  for (var y = 0; y < label.height; y++) {
    if (g[y][0]) edge++;
    if (g[y][label.width - 1]) edge++;
  }
  print('$tag edge ink $edge');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('price against names of different lengths', () async {
    await loadFonts();
    final design =
        LabelDesign.fromBytes(File('/tmp/his.fld').readAsBytesSync())!;
    const names = <String, String>{
      'short': 'AVETRIX 20MG 10TAB',
      'exact28': 'AMOXICILLIN 500MG CAPS 24T',
      'over28': 'AMOXICILLIN 500MG CAPSULES 24 CAPS EXTRA LONG',
    };
    for (final entry in names.entries) {
      final label = await renderDesignLabel(
          design,
          LabelValues(
            pharmacy: 'صيدلية الزين الحديثة',
            itemName: entry.value,
            price: '135.00 جم',
            code: '6224000437435',
            barcode: '6224000437435',
            expiry: '09/2029',
          ));
      report(entry.key, label, priceFrom: 238);
      File('/tmp/price-${entry.key}.png')
          .writeAsBytesSync(await dotsToPng(label));
    }
  });
}
