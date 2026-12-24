import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/barcode_fit.dart';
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

/// One label of the 38 x 12.5 roll, with the bar the printer will draw.
Future<void> prove(String tag, LabelValues values, BarcodeEncode encode,
    {int copies = 1}) async {
  final base = LabelTemplate.ringzRoll;
  final fields = [
    for (final f in base.fields)
      f.kind == LabelFieldKind.barcode ? f.copyWith(encode: encode) : f,
  ];
  final template = base.copyWith(fields: fields, copies: copies);
  final label = await renderLabel(template, values, drawBars: true);
  final bar = fields
      .where((f) => f.kind == LabelFieldKind.barcode && f.visible)
      .firstOrNull!;
  final choice = values.barChoice(bar, room: label.barcodeWidth);
  final code = choice.value;
  final job = labelJob(label: label, code: code, template: template);
  final text = latin1
      .decode(job.where((b) => b == 13 || b == 10 || b >= 32).toList());
  final line = text
      .split('\r\n')
      .firstWhere((l) => l.startsWith('BARCODE'), orElse: () => 'NO BARCODE');
  final fit = fitBarcode(code,
      room: label.barcodeWidth,
      quiet: bar.quietZone,
      allowEan: choice.allowEan);
  // ignore: avoid_print
  print('PROOF $tag size=${label.width}x${label.height} '
      'band=${label.barcodeWidth} quiet=${bar.quietZone} '
      'symbology=${fit?.symbology.name} modules=${fit?.modules} '
      'module=${fit?.module} dots=${fit?.dots} '
      'ends=${(fit?.dots ?? 0) + bar.quietZone * 2} payload=$code');
  // ignore: avoid_print
  print('PROOF $tag line=$line note=${choice.note ?? '-'}');
  // ignore: avoid_print
  print('PROOF $tag print=${text.split('\r\n').firstWhere((l) => l.startsWith('PRINT'), orElse: () => '?')}');
  File('/tmp/$tag.png').writeAsBytesSync(await dotsToPng(label));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  const ean = LabelValues(
    pharmacy: 'صيدلية النور',
    itemName: 'ABIMOL 500MG 20TAB',
    price: '87.50 جم',
    code: '6224000437435',
    barcode: '6224000437435',
    expiry: '06/2028',
    batch: 'B1234',
  );
  const both = LabelValues(
    pharmacy: 'صيدلية النور',
    itemName: 'أوجمنتين 1 جم',
    price: '87.50 جم',
    code: '69881',
    barcode: '6224000437435',
    expiry: '06/2028',
  );
  const short = LabelValues(
    pharmacy: 'صيدلية النور',
    itemName: 'أوجمنتين 1 جم',
    price: '87.50 جم',
    code: '69881',
    expiry: '06/2028',
    batch: 'B1234',
  );

  test('the 38 x 12.5 roll: a box code, then everything in one bar', () async {
    await prove('abimol-2058', ean, BarcodeEncode.itemBarcode);
    await prove('roll-all-2056', short, BarcodeEncode.composite);
    await prove('roll-all-long-2056', ean, BarcodeEncode.composite);
    await prove('roll-all-both-2057', both, BarcodeEncode.composite);
  });
}
