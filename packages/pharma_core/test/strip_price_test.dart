import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

/// سعر الشريط is computed from the data and nothing else: the box price over
/// the units in the box, rounded to the piaster. A box's worth of strips is
/// charged as the box, so the shelf price is never a piaster off.
Item box(String price, int parts) => Item(
      id: 1,
      itemCode: '1',
      name: 'صنف',
      parts: parts,
      salesPrice: Money.parse(price),
      costPrice: Money.parse('10.00'),
    );

void main() {
  test('a box of strips costs exactly the box price', () {
    for (final (price, parts) in [
      ('25.00', 3),
      ('87.50', 2),
      ('10.00', 6),
      ('24.00', 2),
      ('19.90', 7),
    ]) {
      final line = SaleLine.price(
          id: 'L', item: box(price, parts), packs: 0, units: parts);
      expect(line.subtotal, Money.parse(price), reason: '$price over $parts');
      expect(line.packs, 1, reason: 'a box is read as a box');
      expect(line.units, 0, reason: '$price over $parts');
    }
  });

  test('strips inside the box go at the rounded strip price', () {
    Money strip(String price, int parts, int units) => SaleLine.price(
            id: 'L', item: box(price, parts), packs: 0, units: units)
        .subtotal;

    expect(strip('24.00', 2, 1), Money.parse('12.00'));
    expect(strip('87.50', 2, 1), Money.parse('43.75'));
    expect(strip('25.00', 3, 1), Money.parse('8.33'));
    expect(strip('25.00', 3, 2), Money.parse('16.66'));
    expect(strip('10.00', 6, 1), Money.parse('1.67'));
    expect(strip('10.00', 6, 5), Money.parse('8.35'));
  });

  test('boxes and loose strips multiply out on one line', () {
    final line =
        SaleLine.price(id: 'L', item: box('25.00', 3), packs: 2, units: 2);
    expect(line.packs, 2);
    expect(line.units, 2);
    expect(line.subtotal, Money.parse('66.66'));
    expect(line.lineTotal, line.subtotal);
  });

  test('a discount comes off the strip line as it does off any line', () {
    final line = SaleLine.price(
        id: 'L', item: box('24.00', 2), packs: 0, units: 1,
        discountBasisPoints: 1000);
    expect(line.subtotal, Money.parse('12.00'));
    expect(line.lineTotal, Money.parse('10.80'));
  });

  test('an item with one unit per box has no strip at all', () {
    final single = box('30.00', 1);
    expect(stripPriceOf(single.salesPrice, 1), single.salesPrice);
    expect(
      () => SaleLine.price(id: 'L', item: single, packs: 0, units: 1),
      throwsArgumentError,
    );
    expect(SaleLine.price(id: 'L', item: single, packs: 1).subtotal,
        Money.parse('30.00'));
  });

  test('no price and no pack count puts a box a piaster off', () {
    // Every price from a piaster up: the box a full box of strips is charged
    // for is always the box price itself.
    for (var parts = 2; parts <= 12; parts++) {
      for (var piasters = 1; piasters <= 900; piasters++) {
        final price = Money(piasters);
        final item = Item(
          id: 1,
          itemCode: '1',
          name: 'صنف',
          parts: parts,
          salesPrice: price,
          costPrice: Money.zero,
        );
        final whole = SaleLine.price(id: 'L', item: item, packs: 0, units: parts);
        expect(whole.subtotal, price,
            reason: '${price.plain} over $parts strips');
      }
    }
  });

  test('strips never cost more than the box they came out of', () {
    // At real shelf prices the rounded strip price can only ever be a piaster
    // or two above its share, never above the whole box.
    for (var parts = 2; parts <= 12; parts++) {
      for (var piasters = 100; piasters <= 900; piasters++) {
        final price = Money(piasters);
        final item = Item(
          id: 1,
          itemCode: '1',
          name: 'صنف',
          parts: parts,
          salesPrice: price,
          costPrice: Money.zero,
        );
        final loose =
            SaleLine.price(id: 'L', item: item, packs: 0, units: parts - 1);
        expect(loose.subtotal, lessThanOrEqualTo(price),
            reason: '${price.plain} over $parts strips');
      }
    }
  });
}
