import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';

/// His own invoice, GS Farm 82974: every line is a percent off سعر الجمهور,
/// and the pharmacist price is worked out from it, never typed.
Item item(String cost) => Item(
      id: 1,
      itemCode: '100001',
      name: 'صنف',
      parts: 1,
      salesPrice: Money.parse(cost),
      costPrice: Money.parse(cost),
      stockPacks: 0,
      minStockAlert: 0,
    );

PurchaseLine lineFor(String publicPrice, int percent, {int packs = 1}) =>
    PurchaseLine.price(
      id: 'l-$publicPrice-$percent-$packs',
      item: item(publicPrice),
      packs: packs,
      salesPrice: Money.parse(publicPrice),
      costPrice: Money.parse(publicPrice),
      discount: LineDiscount(cents: percent * 100, isPercent: true),
    );

void main() {
  test('his GS Farm invoice adds up line by line', () {
    // gross, percent, the line total on the paper
    const rows = <(String, int, String)>[
      ('76.00', 34, '50.16'),
      ('720.00', 40, '432.00'),
      ('153.00', 28, '110.16'),
      ('135.00', 22, '105.30'),
      ('676.00', 17, '561.08'),
    ];
    var total = Money.zero;
    var gross = Money.zero;
    for (final row in rows) {
      final line = lineFor(row.$1, row.$2);
      expect(line.lineTotal, Money.parse(row.$3), reason: '${row.$1} @ ${row.$2}%');
      total = total + line.lineTotal;
      gross = gross + line.grossValue;
    }
    expect(gross, Money.parse('1760.00'));
    expect(total, Money.parse('1258.70'));
  });

  test('the box price does not move when the quantity does', () {
    final one = lineFor('100.00', 25);
    final ten = lineFor('100.00', 25, packs: 10);
    // سعر الصيدلي is the same on both, and the line total follows the boxes.
    expect(Money(one.lineTotal.piasters ~/ 1), Money.parse('75.00'));
    expect(Money(ten.lineTotal.piasters ~/ 10), Money.parse('75.00'));
    expect(ten.lineTotal, Money.parse('750.00'));
  });

  test('every line multiplies out: boxes × box price = line total', () {
    for (final percent in [0, 5, 17, 25, 34, 40]) {
      for (final packs in [1, 3, 10, 20]) {
        final line = lineFor('87.50', percent, packs: packs);
        final box = Money(line.lineTotal.piasters ~/ packs);
        expect(box.times(packs), line.lineTotal,
            reason: '$percent% over $packs boxes');
      }
    }
  });

  test('a per-line discount saved by an older build still counts', () {
    final line = PurchaseLine.price(
      id: 'l',
      item: item('100.00'),
      packs: 4,
      salesPrice: Money.parse('100.00'),
      costPrice: Money.parse('100.00'),
      discount: const LineDiscount(cents: 1000, isPercent: true, perBox: false),
    );
    expect(line.lineTotal, Money.parse('360.00'));
  });
}
