import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_png.dart';
import 'package:pharmacy_app/data/label_render.dart';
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

const values = LabelValues(
  pharmacy: 'صيدلية النور',
  itemName: 'أوجمنتين 1 جم',
  price: '87.50 جم',
  code: '6224008407430',
  expiry: '06/2028',
  batch: 'B1234',
);

/// The whole 41 x 28 mm page as it leaves the printer: two 38 x 12.5 labels,
/// stacked, each with its bar lying flat.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('the page: two labels, as the roll prints them', () async {
    final template = LabelTemplate.ringzRoll.copyWith(rotation: 90);
    final one = await renderLabel(template, values, drawBars: true);
    final image = await decodeImageFromList(await dotsToPng(one));

    const pageW = 328; // 41 mm at 203 dpi
    const pageH = 224; // 28 mm
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder,
        ui.Rect.fromLTWH(0, 0, pageW.toDouble(), pageH.toDouble()));
    canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, pageW.toDouble(), pageH.toDouble()),
        ui.Paint()..color = const ui.Color(0xFFFFFFFF));
    canvas.drawImage(image, const ui.Offset(12, 4), ui.Paint());
    canvas.drawImage(image, const ui.Offset(12, 116), ui.Paint());
    final picture = recorder.endRecording();
    final out = await picture.toImage(pageW, pageH);
    final data = await out.toByteData(format: ui.ImageByteFormat.png);
    File('/tmp/roll-page-41x28.png')
        .writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
    out.dispose();
    picture.dispose();
    // ignore: avoid_print
    print('PAGE 328x224 label=${one.width}x${one.height}');
  });
}
