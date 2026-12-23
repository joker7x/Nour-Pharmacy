import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_png.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';

Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  arabic.addFont(Future.value(ByteData.view(
      File('assets/fonts/IBMPlexSansArabic-Regular.ttf').readAsBytesSync().buffer)));
  await arabic.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  test('two ITF labels to check the decoder', () async {
    for (final code in ['06224000437435', '1000040929']) {
      final t = LabelTemplate.shipped;
      final label = await renderLabel(
          t,
          LabelValues(
              pharmacy: 'صيدلية النور',
              itemName: 'AVETRIX 100GM GEL',
              price: '135.00',
              code: code,
              barcode: code,
              expiry: '01/29'),
          drawBars: true);
      File('/tmp/itf-$code.png').writeAsBytesSync(await dotsToPng(label));
    }
  });
}
