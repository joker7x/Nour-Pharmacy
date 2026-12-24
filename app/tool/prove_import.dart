import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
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

const shop = 'صيدلية الزين الحديثة';
const values = LabelValues(
  pharmacy: shop,
  itemName: 'AVETRIX 20MG 10TAB',
  price: '135.00 جم',
  code: '6224000437435',
  barcode: '6224000437435',
  expiry: '09/2029',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('import every design in the zip', () async {
    await loadFonts();
    const dir = '/tmp/pf/PharmaFly Pharmacy';
    final files = Directory(dir)
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.fld'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      final design = LabelDesign.fromBytes(file.readAsBytesSync(),
          fileName: file.uri.pathSegments.last);
      final label = file.uri.pathSegments.last.replaceAll(' ', '-');
      if (design == null) {
        print('IMPORT $label -> refused');
        continue;
      }
      print('IMPORT $label name="${design.name}" '
          'label=${design.widthCm}x${design.heightCm}cm '
          'page=${design.pageWidthCm}x${design.pageHeightCm}cm '
          'grid=${design.columns}x${design.rows} '
          'margins=${design.topMarginCm}/${design.leftMarginCm} '
          'gaps=${design.hGapCm}/${design.vGapCm} '
          'dots=${design.widthDots}x${design.heightDots} '
          'elements=${design.elements.length} '
          'types=${design.elements.map((e) => e.type).toList()} '
          'unknown=${design.unknownTypes}');
      final page = await renderDesignPage(design, const [
        values,
        LabelValues(
          pharmacy: shop,
          itemName: 'LORATIN 10MG 20T',
          price: '42.00 جم',
          code: '6666660905',
          barcode: '6666660905',
          expiry: '11/2027',
        ),
      ]);
      File('/tmp/import-$label.png').writeAsBytesSync(await dotsToPng(page));
      final one = await renderDesignLabel(design, values);
      File('/tmp/one-$label.png').writeAsBytesSync(await dotsToPng(one));
      final shown =
          await renderDesignPage(design, const [values], sample: true);
      File('/tmp/import-$label-sample.png')
          .writeAsBytesSync(await dotsToPng(shown));
    }
    final his = LabelDesign.fromBytes(File('/tmp/his.fld').readAsBytesSync(),
        fileName: 'الاساسي ركززز-fb804de3-cd8f63d0.fld');
    if (his != null) {
      final one = await renderDesignLabel(his, values);
      File('/tmp/import-his-avetrix.png').writeAsBytesSync(await dotsToPng(one));
      print('HIS band left=${one.barcodeLeft} right=${one.barcodeLeft + one.barcodeWidth} '
          'width=${one.barcodeWidth} top=${one.barcodeTop} high=${one.barcodeHeight}');
      final ten = await renderDesignLabel(
          his,
          const LabelValues(
            pharmacy: shop,
            itemName: 'LORATIN 10MG 20T',
            price: '42.00 جم',
            code: '6666660905',
            barcode: '6666660905',
            expiry: '11/2027',
          ));
      File('/tmp/import-his-ten.png').writeAsBytesSync(await dotsToPng(ten));
      print('HIS10 band left=${ten.barcodeLeft} right=${ten.barcodeLeft + ten.barcodeWidth} '
          'width=${ten.barcodeWidth}');
    }
  });
}
