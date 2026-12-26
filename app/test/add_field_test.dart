import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';
import 'package:pharmacy_app/features/more/add_field_sheet.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// «أضف حقل»: what each choice becomes, and that it really lands on the paper.
void main() {
  setUpAll(() async {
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
    // The real icon font, so the render shows the icons he will see rather
    // than empty boxes.
    final icons = FontLoader('MaterialIcons');
    final path =
        '${Platform.environment['FLUTTER_ROOT'] ?? '/downloads/toolchain/flutter'}'
        '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
    if (File(path).existsSync()) {
      icons.addFont(
          Future.value(ByteData.view(File(path).readAsBytesSync().buffer)));
      await icons.load();
    }
  });

  test('every choice becomes a field he can place', () {
    for (final choice in AddFieldChoice.values) {
      final field = fieldForChoice(choice, text: 'x', x: 10, y: 20);
      expect(field.placed, isTrue, reason: '$choice has a place');
      expect(field.x, 10);
      expect(field.y, 20);
      expect(field.visible, isTrue);
    }
    expect(
        fieldForChoice(AddFieldChoice.date, text: '06/2028', x: 1, y: 2).text,
        '06/2028');
    expect(fieldForChoice(AddFieldChoice.price, x: 1, y: 2).kind,
        LabelFieldKind.price);
  });

  test('an added line is drawn on the sticker, inside its edge', () async {
    final template = LabelTemplate(
      name: '38 x 12.5',
      widthMm: 38,
      heightMm: 12.5,
      fields: [
        const LabelField(kind: LabelFieldKind.pharmacy),
        const LabelField(kind: LabelFieldKind.itemName),
        const LabelField(kind: LabelFieldKind.barcode, height: 34),
        // The one he added: a typed date, placed by hand.
        fieldForChoice(AddFieldChoice.date, text: '06/2028', x: 8, y: 70),
      ],
    );
    const values = LabelValues(
      pharmacy: 'صيدلية النور',
      itemName: 'اوجمنتين 1 جم',
      price: '87.50',
      barcode: '6221034567890',
      expiry: '06/2028',
    );
    final bitmap = await renderLabel(template, values, drawBars: true);
    final box = bitmap.boxes.last;
    print('ADDED BOX $box');
    expect(box.isEmpty, isFalse, reason: 'the added line is on the sticker');
    expect(box.left, greaterThanOrEqualTo(0));
    expect(box.right, lessThanOrEqualTo(bitmap.width));
    expect(box.bottom, lessThanOrEqualTo(bitmap.height));
  });

  testWidgets('the add-field list', (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(kPalette),
      home: Scaffold(
        backgroundColor: kPalette.app,
        body: Align(
          alignment: Alignment.bottomCenter,
          child: AddFieldSheet(itemExpiry: '06/2028'),
        ),
      ),
    ));
    await tester.pump();
    for (final label in const [
      'تاريخ',
      'السعر',
      'اسم الصنف',
      'اسم الصيدلية',
      'رقم التشغيلة',
      'سطر حر'
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    await expectLater(find.byType(AddFieldSheet),
        matchesGoldenFile('goldens/add_field_sheet.png'));
  });
}
