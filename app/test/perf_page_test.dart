import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/native.dart';

void main() {
  test('first page against the whole shelf', () async {
    final dir = Directory.systemTemp.createTempSync('page');
    File('/tmp/base2.sqlite').copySync('${dir.path}/pharmacy.sqlite');
    final db = PharmacyDatabase.open(dir.path);
    final store = DriftPharmacyStore(db);
    await store.appSettings();

    final t0 = Stopwatch()..start();
    final first = await store.itemsPage(offset: 0, limit: 60);
    print('first page ${first.length} rows: ${t0.elapsedMilliseconds} ms');

    final t1 = Stopwatch()..start();
    final count = await store.itemsPageCount(inStockOnly: true);
    print('count in stock $count: ${t1.elapsedMilliseconds} ms');

    final t2 = Stopwatch()..start();
    final all = await store.allItems();
    print('whole shelf ${all.length} rows: ${t2.elapsedMilliseconds} ms');

    final t3 = Stopwatch()..start();
    final one = await store.itemById(all[100].id);
    print('one row after a save: ${t3.elapsedMilliseconds} ms '
        '(${one?.name})');
    await db.close();
  }, timeout: const Timeout(Duration(minutes: 4)));
}
