import 'package:drift/native.dart';
import 'package:pharma_core/native.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';
import 'sqlite_setup.dart';

/// Selling one loose strip: does the shelf lose one strip, or a whole box?
void main() {
  useSystemSqlite();

  test('one strip sold takes one strip off the shelf', () async {
    final db = PharmacyDatabase(NativeDatabase.memory());
    final store = DriftPharmacyStore(db);
    // نوفالين قطرة: a box of 8, 49 boxes and 6 loose strips on the shelf.
    final item = Item(
      id: 1,
      itemCode: '7000000000061',
      name: 'نوفالين قطرة',
      parts: 8,
      salesPrice: Money.parse('59.81'),
      costPrice: Money.parse('40.00'),
      stockPacks: 49,
      stockUnits: 6,
      minStockAlert: 18,
      expiryDate: '2027-09-30',
    );
    await store.upsertItem(item);

    final before = (await store.itemById(1))!;
    print('STRIP before: packs=${before.stockPacks} units=${before.stockUnits} '
        'strips=${before.stripsOnHand}');

    final saved = await SaveSale(store: store, clock: () => saleAt)(SaleRequest(
      ticketId: 'STRIP-1',
      shiftId: saleShiftId,
      cashierName: cashier,
      at: saleAt,
      lines: [SaleLineDraft(item: before, packs: 0, units: 1)],
    ));
    final after = (await store.itemById(1))!;
    final moves = await store.movementsForItem(1);
    print('STRIP sale total=${saved.ticket.grandTotal.plain} '
        'unitPrice=${saved.ticket.lines.first.unitPrice.plain}');
    print('STRIP after: packs=${after.stockPacks} units=${after.stockUnits} '
        'strips=${after.stripsOnHand}');
    for (final m in moves) {
      print('STRIP movement ${m.refType} packs=${m.packsDelta} '
          'units=${m.unitsDelta} at=${m.at}');
    }
    expect(after.stripsOnHand, before.stripsOnHand - 1);
    await db.close();
  });
}
