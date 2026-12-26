import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';

/// A field he dragged lands where he put it; a field he never dragged lands
/// exactly where it lands today, so his saved stickers do not move under him.
void main() {
  setUpAll(() {
    // The label is drawn with the real Arabic font, the same one the printer's
    // bitmap carries.
    final dir = Directory.systemTemp.createTempSync('fonts');
    for (final file in [
      'IBMPlexSansArabic-Regular.ttf',
      'IBMPlexSansArabic-Bold.ttf',
    ]) {
      final path = '/downloads/src/pharmacy-app/app/assets/fonts/$file';
      if (File(path).existsSync()) {
        File(path).copySync('${dir.path}/$file');
      }
    }
    final loader = FontLoader('IBM Plex Sans Arabic');
    for (final file in dir.listSync().whereType<File>()) {
      loader
          .addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    }
    loader.load();
  });

  LabelTemplate roll({int? nameX, int? nameY}) => LabelTemplate(
        name: '38 x 12.5',
        widthMm: 38,
        heightMm: 12.5,
        fields: [
          const LabelField(kind: LabelFieldKind.pharmacy),
          LabelField(kind: LabelFieldKind.itemName, x: nameX, y: nameY),
          const LabelField(kind: LabelFieldKind.price),
          const LabelField(kind: LabelFieldKind.expiry),
          const LabelField(kind: LabelFieldKind.barcode, height: 34),
        ],
      );

  const values = LabelValues(
    pharmacy: 'صيدلية النور',
    itemName: 'اوجمنتين 1 جم',
    price: '87.50',
    code: '6221034567890',
    barcode: '6221034567890',
    expiry: '06/2028',
    batch: '',
  );

  test('a sticker with nothing dragged keeps its exact dots', () async {
    final bitmap = await renderLabel(roll(), values);
    final digest = sha256.convert(bitmap.rows).toString();
    print('SHORT ROLL ${bitmap.width}x${bitmap.height} $digest');
    expect(bitmap.width, 304);
    expect(digest,
        '640da973f551cff8a3424ee9f890d0e104e8991fe7313bea3eba56b299da6812',
        reason: 'a sticker he never dragged is the same sticker, dot for dot');
  });

  test('a field he dragged lands where he put it', () async {
    final untouched = await renderLabel(roll(), values);
    final moved = await renderLabel(roll(nameX: 20, nameY: 66), values);
    expect(sha256.convert(moved.rows).toString(),
        isNot(sha256.convert(untouched.rows).toString()));
    // The name is drawn inside the sticker, not above or below it.
    expect(moved.height, untouched.height);
    expect(moved.width, untouched.width);
  });

  test('the render says where each field landed', () async {
    final template = roll();
    final bitmap = await renderLabel(template, values);
    expect(bitmap.boxes.length, template.fields.length);
    final name = template.fields
        .indexWhere((field) => field.kind == LabelFieldKind.itemName);
    final box = bitmap.boxes[name];
    expect(box.isEmpty, isFalse, reason: 'the item name was drawn');
    expect(box.left, greaterThanOrEqualTo(0));
    expect(box.top, greaterThanOrEqualTo(0));
    expect(box.right, lessThanOrEqualTo(bitmap.width));
    expect(box.bottom, lessThanOrEqualTo(bitmap.height));

    // The same sticker with the name dragged somewhere else reports the box
    // where he put it, which is what the handle has to sit on.
    final moved = await renderLabel(roll(nameX: 20, nameY: 66), values);
    final movedBox = moved.boxes[name];
    expect(movedBox.left, closeTo(20, 2));
    expect(movedBox.top, closeTo(66, 2));
  });

  test('a position survives being saved and read back', () {
    final field = const LabelField(kind: LabelFieldKind.itemName, x: 20, y: 66);
    final again = LabelField.fromJson(field.toJson());
    expect(again.x, 20);
    expect(again.y, 66);
    expect(again.placed, isTrue);
    expect(const LabelField(kind: LabelFieldKind.itemName).placed, isFalse);
  });
}
