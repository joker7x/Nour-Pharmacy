import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_template.dart';
import 'package:pharmacy_app/features/more/sticker_drag_layer.dart';

/// The finger on the sticker: which field a touch means, and where it lands.
void main() {
  const fields = [
    LabelField(kind: LabelFieldKind.pharmacy),
    LabelField(kind: LabelFieldKind.itemName),
    LabelField(kind: LabelFieldKind.barcode, height: 34),
  ];

  testWidgets('a touch picks the smallest field under it', (tester) async {
    // The name sits inside the barcode's band: a wide bar with a line on it.
    final boxes = [
      const Rect.fromLTWH(2, 2, 80, 18),
      const Rect.fromLTWH(20, 40, 100, 18),
      const Rect.fromLTWH(0, 30, 300, 40),
    ];
    var picked = -1;
    int? movedX;
    int? movedY;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 304,
            height: 100,
            child: StatefulBuilder(
              builder: (context, setState) => StickerDragLayer(
                boxes: boxes,
                scale: 1,
                fields: fields,
                dotsWide: 304,
                dotsHigh: 100,
                picked: picked,
                onPicked: (value) => setState(() => picked = value),
                onMoved: (index, x, y) {
                  movedX = x;
                  movedY = y;
                },
                child: const ColoredBox(
                    key: ValueKey('sticker'), color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    ));

    // Touch the name where it overlaps the bar: the name is the smaller box.
    final sticker = tester.getRect(find.byKey(const ValueKey('sticker')));
    final gesture =
        await tester.startGesture(sticker.topLeft + const Offset(50, 45));
    await tester.pump();
    expect(picked, 1, reason: 'the line inside the band is what he touched');

    await gesture.moveBy(const Offset(30, 12));
    await tester.pump();
    await gesture.up();

    // The name was drawn at (20, 40) and moved by (30, 12).
    expect(movedX, 50);
    expect(movedY, 52);
  });

  testWidgets('a line on the bottom edge can still be grabbed', (tester) async {
    // The name sits hard against the bottom of the sticker.
    final boxes = [const Rect.fromLTWH(10, 78, 100, 18)];
    var picked = -1;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 304,
            height: 100,
            child: StatefulBuilder(
              builder: (context, setState) => StickerDragLayer(
                boxes: boxes,
                scale: 1,
                fields: const [LabelField(kind: LabelFieldKind.itemName)],
                dotsWide: 304,
                dotsHigh: 100,
                picked: picked,
                onPicked: (value) => setState(() => picked = value),
                onMoved: (index, x, y) {},
                child: const ColoredBox(
                    key: ValueKey('sticker'), color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    ));
    final sticker = tester.getRect(find.byKey(const ValueKey('sticker')));
    // Four dots below the last line, still inside the sticker.
    // Three dots past the box's own bottom edge: outside the box, inside the
    // sticker, inside the slack, so the line can still be taken hold of.
    final gesture =
        await tester.startGesture(sticker.topLeft + const Offset(60, 99));
    await tester.pump();
    await gesture.up();
    expect(picked, 0, reason: 'the slack under the line is still the line');
  });

  testWidgets('a field cannot be dragged off the sticker', (tester) async {
    final boxes = [const Rect.fromLTWH(10, 10, 60, 18)];
    int? x;
    int? y;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 304,
            height: 100,
            child: StickerDragLayer(
              boxes: boxes,
              scale: 1,
              fields: const [LabelField(kind: LabelFieldKind.itemName)],
              dotsWide: 304,
              dotsHigh: 100,
              picked: 0,
              onMoved: (index, movedX, movedY) {
                x = movedX;
                y = movedY;
              },
              child: const ColoredBox(
                  key: ValueKey('sticker'), color: Colors.white),
            ),
          ),
        ),
      ),
    ));

    final sticker = tester.getRect(find.byKey(const ValueKey('sticker')));
    final gesture =
        await tester.startGesture(sticker.topLeft + const Offset(20, 12));
    await gesture.moveBy(const Offset(-500, -500));
    await tester.pump();
    await gesture.up();
    expect(x, 0);
    expect(y, 0);

    final down =
        await tester.startGesture(sticker.topLeft + const Offset(20, 12));
    await down.moveBy(const Offset(900, 900));
    await tester.pump();
    await down.up();
    expect(x, 303);
    expect(y, 99);
  });
}
