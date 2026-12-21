import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_bitmap.dart';
import 'package:pharmacy_app/data/label_png.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';
import 'package:pharmacy_app/data/label_tspl.dart';

/// The label lays itself out on the paper: he picks 38 × 25, 40 × 25, 50 × 30
/// or his own two numbers, and every type size, the bar's height and the white
/// round the edge come from that. No dead band under the last line, and no
/// label in a run without its bar.
Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    final bytes = File(file).readAsBytesSync();
    arabic.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await arabic.load();
}

const values = LabelValues(
  pharmacy: 'صيدلية النور',
  itemName: 'أوجمنتين 1 جم',
  price: '87.50 جم',
  code: '6224008407430',
  expiry: '06/2028',
  batch: 'B1234',
);

/// The last row of the drawing that carries ink.
int lastInkRow(LabelBitmap label) {
  for (var y = label.height - 1; y >= 0; y--) {
    for (var x = 0; x < label.width; x++) {
      if (label.rows[y * label.rowBytes + (x >> 3)] & (0x80 >> (x & 7)) != 0) {
        return y;
      }
    }
  }
  return -1;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  final sizes = [
    const LabelTemplate(name: '38 × 25'),
    const LabelTemplate(name: '40 × 25', widthMm: 40, heightMm: 25),
    const LabelTemplate(name: '50 × 30', widthMm: 50, heightMm: 30),
    const LabelTemplate(name: '33 × 21', widthMm: 33, heightMm: 21),
  ];

  for (final template in sizes) {
    test('${template.name} fills its paper and keeps its bar', () async {
      final fitted = template.autoFitLayout();
      final margin = LabelTemplate.marginFor(template.widthMm);
      final usable = template.heightMm * 8 - margin * 2;

      var total = 0.0;
      var lines = 0;
      for (final field in fitted.fields.where((f) => f.visible)) {
        if (field.kind == LabelFieldKind.barcode) {
          total += field.height;
          continue;
        }
        total += field.fontSize * 1.15;
        lines++;
      }
      total += (lines - 1).toDouble();
      expect(total, closeTo(usable, 3));

      final label = await renderLabel(template, values);
      expect(label.barcodeHeight, greaterThanOrEqualTo(24));
      expect(label.barcodeTop + label.barcodeHeight,
          lessThanOrEqualTo(template.heightMm * 8));
      final bottom = lastInkRow(label);
      expect(bottom, greaterThanOrEqualTo(template.heightMm * 8 - margin - 8));

      File('/tmp/label-${template.widthMm}x${template.heightMm}.png')
          .writeAsBytesSync(await dotsToPng(label));
    });
  }

  test('a run of copies all carry the bar, the last one included', () async {
    final template = const LabelTemplate(name: '38 × 25', copies: 3);
    final label = await renderLabel(template, values);
    final job = labelJob(label: label, code: values.code, template: template);
    final text = String.fromCharCodes(job.where((b) => b < 128));
    expect('BARCODE'.allMatches(text).length, 1);
    expect(text.contains('COPIES 3') || text.contains('PRINT 3'), isTrue);
  });

  test('turning auto-fit off prints the numbers he set by hand', () async {
    final template = const LabelTemplate(name: 'يدوي', autoFit: false);
    final fitted = template.autoFitLayout();
    expect(fitted.fields.first.fontSize, template.fields.first.fontSize);
    expect(
        fitted.fields.firstWhere((f) => f.kind == LabelFieldKind.barcode).height,
        template.fields
            .firstWhere((f) => f.kind == LabelFieldKind.barcode)
            .height);
  });
}
