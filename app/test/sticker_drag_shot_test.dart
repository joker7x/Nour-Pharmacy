import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_png.dart';
import 'package:pharmacy_app/data/label_render.dart';
import 'package:pharmacy_app/data/label_template.dart';
import 'package:pharmacy_app/features/more/sticker_drag_layer.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// The sticker area of the settings page, with the handle on the field he
/// picked: the same widget the page draws, at three times the size.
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

  testWidgets('the sticker with a handle on the picked field', (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final template = LabelTemplate(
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
    const values = LabelValues(
      pharmacy: 'صيدلية النور',
      itemName: 'اوجمنتين 1 جم',
      price: '87.50',
      barcode: '6221034567890',
      expiry: '06/2028',
    );
    final bitmap = await tester
        .runAsync(() => renderLabel(template, values, drawBars: true));
    final png = await tester.runAsync(() => dotsToPng(bitmap!));
    // Decoded here, not by the widget: a golden paints a RawImage, and an
    // Image.memory that has not finished decoding paints nothing.
    final uiImage = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(png!);
      final frame = await codec.getNextFrame();
      return frame.image;
    });
    final scale = 1.2;

    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(kPalette),
      home: Scaffold(
        backgroundColor: kPalette.app,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(2),
              width: bitmap!.width * scale,
              height: bitmap.height * scale,
              child: StickerDragLayer(
                boxes: bitmap.boxes,
                scale: scale,
                fields: template.fields,
                dotsWide: bitmap.width,
                dotsHigh: bitmap.height,
                picked: 1,
                onMoved: (index, x, y) {},
                child: RawImage(image: uiImage, fit: BoxFit.fill),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pump();
    await expectLater(find.byType(StickerDragLayer),
        matchesGoldenFile('goldens/sticker_drag_editor.png'));
  });
}
