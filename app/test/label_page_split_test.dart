import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_printer.dart';

/// The number on the button has to be the number of stickers that come out,
/// and no sticker may be printed onto a blank cell. A page carries two
/// stickers in the two-up modes, one in the single mode, so a batch of `n`
/// always prints exactly `n` stickers.
void main() {
  test('a batch prints exactly its own count, in every page mode', () {
    for (final twoUp in [true, false]) {
      for (var copies = 1; copies <= 61; copies++) {
        final split = labelPageSplit(copies, twoUp: twoUp);
        final stickers = twoUp ? split.full * 2 + split.tail : split.full;
        expect(stickers, copies,
            reason: 'twoUp=$twoUp copies=$copies printed $stickers');
        if (twoUp) {
          expect(split.tail, copies.isOdd ? 1 : 0);
          expect(split.full, copies ~/ 2);
        } else {
          expect(split.tail, 0);
        }
      }
    }
  });

  test('a zero or negative count is one sticker, never none', () {
    expect(labelPageSplit(0, twoUp: true).full +
            labelPageSplit(0, twoUp: true).tail,
        1);
    expect(labelPageSplit(-3, twoUp: false).full, 1);
  });
}
