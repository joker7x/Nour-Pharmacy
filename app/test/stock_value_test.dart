import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/seed.dart';
import 'package:pharmacy_app/data/stock_value.dart';

Item item(String price, String cost,
        {required int packs, required int units, required int parts}) =>
    Item(
      id: 1,
      itemCode: 'x',
      name: 'x',
      parts: parts,
      salesPrice: Money.parse(price),
      costPrice: Money.parse(cost),
      stockPacks: packs,
      stockUnits: units,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a loose unit is a fraction of a box', () {
    // ABIMOL 500MG 20TAB: 9 boxes and 1 unit at 2 per box is 9.5 boxes, and
    // at 24.00 that is 228.00 — not 216.00.
    final abimol = item('24.00', '16.93', packs: 9, units: 1, parts: 2);
    expect(stockValue([abimol]), Money.parse('228.00'));
  });

  test('the whole catalog ties to the file', () async {
    final store = MemoryPharmacyStore(items: const [], vendors: const []);
    await loadStock(store);
    final items = await store.allItems();
    expect(stockValue(items), Money.parse('1142967.75'));
    expect(stockValue(items, atCost: true), Money.parse('771334.13'));
  });
}
