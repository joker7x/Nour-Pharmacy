import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_png.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';
import 'package:pharmacy_app/data/label_tspl.dart';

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('the exact bytes for the 38 x 12.5 roll', () async {
    // The device setting that turned a label on its side earlier tonight.
    final template = LabelTemplate.ringzRoll.copyWith(rotation: 90);
    final label = await renderLabel(template, values);
    final preview = await renderLabel(template, values, drawBars: true);
    final job = labelJob(label: label, code: values.code, template: template);
    final text = latin1
        .decode(job.where((b) => b == 13 || b == 10 || b >= 32).toList());
    final head = text.split('\r\n').take(6).join(' | ');

    // ignore: avoid_print
    print('PROOF bitmap=${label.width}x${label.height} '
        'rowBytes=${label.rowBytes} band=${label.barcodeHeight}@${label.barcodeTop}');
    // ignore: avoid_print
    final bar = text
        .split('\r\n')
        .firstWhere((line) => line.startsWith('BARCODE'), orElse: () => 'none');
    print('PROOF job=$head');
    print('PROOF bar=$bar');
    print('PROOF last=${text.split('\r\n').lastWhere((l) => l.isNotEmpty)}');

    File('/tmp/roll-fixed-proof.png')
        .writeAsBytesSync(await dotsToPng(preview));

    // The same code, asked for a turn on square paper: the turn still works,
    // it is only refused where it cannot fit.
    final square = LabelTemplate.ringzRoll
        .copyWith(rotation: 90, heightMm: 38);
    final squareLabel = await renderLabel(square, values, drawBars: true);
    File('/tmp/roll-square-turn.png')
        .writeAsBytesSync(await dotsToPng(squareLabel));
    print('PROOF square=${squareLabel.width}x${squareLabel.height}');
  });
}
