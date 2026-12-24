import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/sale/sale_controller.dart';

/// The cart counts in strips, and a box's worth of strips reads as a box on
/// the line: the price he sees is the box price, never the rounded strip price
/// added up.
Item pill({int parts = 2, String price = '24.00', int id = 1}) => Item(
      id: id,
      itemCode: '10000$id',
      name: 'أبيمول 500 مجم',
      parts: parts,
      salesPrice: Money.parse(price),
      costPrice: Money.parse('16.93'),
      stockPacks: 9,
      minStockAlert: 10,
      expiryDate: '2026-11-30',
    );

ProviderContainer open(Item item) {
  final store = MemoryPharmacyStore(items: [item], vendors: const []);
  final container = ProviderContainer(
    overrides: [storeProvider.overrideWithValue(store)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('two strips of a two-per-box item are one box at 24.00', () {
    final item = pill();
    final sale = open(item).read(saleControllerProvider.notifier);
    sale.scan(item);
    expect(sale.state.lines.first.units, 1);
    sale.scan(item);
    final line = sale.state.lines.first;
    expect(line.packs, 1);
    expect(line.units, 0);
    final priced = SaleLine.price(
        id: 'L', item: line.item, packs: line.packs, units: line.units);
    expect(priced.subtotal, Money.parse('24.00'));
  });

  test('three strips of a three-per-box item are one box at 25.00', () {
    final item = pill(parts: 3, price: '25.00');
    final sale = open(item).read(saleControllerProvider.notifier);
    sale.setQuantity(0, 0);
    sale.addItem(item, packs: 0, units: 3);
    final line = sale.state.lines.first;
    expect(line.packs, 1);
    expect(line.units, 0);
    final priced = SaleLine.price(
        id: 'L', item: line.item, packs: line.packs, units: line.units);
    expect(priced.subtotal, Money.parse('25.00'));
  });

  test('a strip of a box that does not divide evenly is the rounded share',
      () {
    final item = pill(parts: 3, price: '25.00');
    final sale = open(item).read(saleControllerProvider.notifier);
    sale.addItem(item, packs: 0, units: 1);
    final line = sale.state.lines.first;
    expect(line.units, 1);
    expect(
        SaleLine.price(
                id: 'L', item: line.item, packs: line.packs, units: line.units)
            .subtotal,
        Money.parse('8.33'));
  });

  test('an item with one unit per box has no strip on the sale screen', () {
    final single = pill(parts: 1, price: '30.00');
    final sale = open(single).read(saleControllerProvider.notifier);
    expect(sale.defaultUnit(single), SaleUnit.pack);
    sale.scan(single);
    expect(sale.state.lines.first.packs, 1);
    expect(sale.state.lines.first.units, 0);
  });
}
