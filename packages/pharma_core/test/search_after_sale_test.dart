import 'package:drift/native.dart';
import 'package:pharma_core/native.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';
import 'sqlite_setup.dart';

/// The auditor's sequence: sell something, then search for a name that is on
/// the shelf. Does the search still find it?
void main() {
  useSystemSqlite();

  test('search finds the shelf again after a sale is saved', () async {
    final db = PharmacyDatabase(NativeDatabase.memory());
    final store = DriftPharmacyStore(db);
    for (final item in shelf) {
      await store.upsertItem(item);
    }

    var hits = await store.searchItems('أوجمنتين', limit: 6);
    print('SEARCH before sale: ${hits.map((i) => i.name).toList()}');

    final item = (await store.itemById(1))!;
    await SaveSale(store: store, clock: () => saleAt)(SaleRequest(
      ticketId: 'S-1',
      shiftId: saleShiftId,
      cashierName: cashier,
      at: saleAt,
      lines: [SaleLineDraft(item: item, packs: 0, units: 1)],
    ));

    hits = await store.searchItems('أوجمنتين', limit: 6);
    print('SEARCH after sale (same query): ${hits.map((i) => i.name).toList()}');
    final again = await store.searchItems('أوجمنتين 1 جم', limit: 6);
    print('SEARCH after sale (full name): ${again.map((i) => i.name).toList()}');
    final byCode = await store.searchItems('100001', limit: 6);
    print('SEARCH after sale (code): ${byCode.map((i) => i.name).toList()}');

    expect(hits, isNotEmpty, reason: 'the shelf is still searchable');
    await db.close();
  });
}
