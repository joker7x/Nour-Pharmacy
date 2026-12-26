import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/native.dart';
import 'package:pharmacy_app/data/item_search.dart';
import 'package:pharmacy_app/data/shop_stats.dart';

/// How long the heavy reads actually take on his own shop, measured on this
/// machine against a copy of the database he downloaded.
void main() {
  test('what the screens cost', () async {
    final dir = Directory.systemTemp.createTempSync('perf');
    File('/tmp/base2.sqlite').copySync('${dir.path}/pharmacy.sqlite');
    final db = PharmacyDatabase.open(dir.path);
    final store = DriftPharmacyStore(db);
    // Warm the database file open, the way a launch does.
    await store.appSettings();

    final t0 = Stopwatch()..start();
    final items = await store.allItems();
    print('allItems ${items.length} rows in ${t0.elapsedMilliseconds} ms');

    final t1 = Stopwatch()..start();
    final inStock = await store.itemsInStockCount();
    final short = await store.shortageCount();
    final expiring = await store.expiringCount();
    print('home counts ($inStock/$short/$expiring) in '
        '${t1.elapsedMilliseconds} ms');

    final t2 = Stopwatch()..start();
    final today = await store.ticketsForDate('2026-12-26');
    print('today tickets ${today.length} in ${t2.elapsedMilliseconds} ms');

    final t3 = Stopwatch()..start();
    final stats = await ShopStats.load(store);
    print('ShopStats.load in ${t3.elapsedMilliseconds} ms '
        '(${stats.items.length} items, ${stats.tickets.length} tickets, '
        '${stats.customers} customers)');

    final t4 = Stopwatch()..start();
    final vendors = await store.vendors();
    final customers = await store.customers();
    print('vendors ${vendors.length} + customers ${customers.length} in '
        '${t4.elapsedMilliseconds} ms');

    // What one keystroke in the search box used to cost: fold and match every
    // row in Dart, on the frame.
    final t5 = Stopwatch()..start();
    var hits = 0;
    for (final item in items) {
      if (itemMatchesQuery(item, 'Adol')) hits++;
    }
    print('one search keystroke over ${items.length} items: '
        '${t5.elapsedMilliseconds} ms ($hits hits)');

    await db.close();
  }, timeout: const Timeout(Duration(minutes: 5)));
}
