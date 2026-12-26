import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_png.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';
import 'package:pharmacy_app/features/more/add_field_sheet.dart';

/// The sticker with a line he added, next to the sticker without it.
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
  });

  const values = LabelValues(
    pharmacy: 'صيدلية النور',
    itemName: 'اوجمنتين 1 جم',
    price: '87.50',
    barcode: '6221034567890',
    expiry: '06/2028',
  );

  test('draw the sticker with an added date line', () async {
    final base = LabelTemplate(
      name: '38 x 12.5',
      widthMm: 38,
      heightMm: 12.5,
      fields: const [
        LabelField(kind: LabelFieldKind.pharmacy),
        LabelField(kind: LabelFieldKind.itemName),
        LabelField(kind: LabelFieldKind.price),
        LabelField(kind: LabelFieldKind.expiry),
        LabelField(kind: LabelFieldKind.barcode, height: 34),
      ],
    );
    // Where the screen would put it: the bottom edge, which the layout leaves
    // free below the item's name.
    final withAdded = base.copyWith(fields: [
      ...base.fields,
      fieldForChoice(AddFieldChoice.date, text: 'تاريخ 06/2028', x: 150, y: 4),
    ]);
    final before = await renderLabel(base, values, drawBars: true);
    File('/downloads/label-no-added-field.png')
        .writeAsBytesSync(await dotsToPng(before));
    final after = await renderLabel(withAdded, values, drawBars: true);
    File('/downloads/label-with-added-field.png')
        .writeAsBytesSync(await dotsToPng(after));
    print('ADDED ${after.boxes.last}');
  });
}
