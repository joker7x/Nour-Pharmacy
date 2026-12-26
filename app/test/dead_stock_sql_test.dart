import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/native.dart';
import 'package:pharmacy_app/data/shop_stats.dart';

/// Dead stock, two ways, on his own database: the Dart path the screens use
/// today, and the SQL that reads the ticket lines directly. They have to agree
/// to the item before anything switches over.
void main() {
  test('dead stock: Dart and SQL agree', () async {
    final dir = Directory.systemTemp.createTempSync('dead');
    File('/tmp/base2.sqlite').copySync('${dir.path}/pharmacy.sqlite');
    final db = PharmacyDatabase.open(dir.path);
    final store = DriftPharmacyStore(db);

    final stats = await ShopStats.load(store);
    print('DART dead=${stats.dead} shortages=${stats.shortages} '
        'expiring=${stats.expiring} customers=${stats.customers}');

    final row = await db
        .customSelect(
          "SELECT COUNT(*) AS n FROM items i WHERE i.hidden = 0 "
          "AND i.stock_packs > 0 "
          "AND NOT EXISTS (SELECT 1 FROM pos_tickets t, json_each(t.lines) j "
          "  WHERE CAST(json_extract(j.value, '\$.itemId') AS INTEGER) = i.id "
          "  AND t.status = 'completed' "
          "  AND date(substr(t.date_iso, 1, 10)) >= date('now', '-90 day'))",
        )
        .getSingle();
    final sql = row.read<int>('n');
    print('SQL  dead=$sql');
    // The same question asked in one pass over the ticket lines instead of a
    // subquery per item: 55,787 ms became 32 ms on his database, same 1,318.
    // This is the shape the screens will read, so it is pinned here beside the
    // slow one it replaces.
    final watch = Stopwatch()..start();
    final fastRow = await db
        .customSelect(
          "SELECT COUNT(*) AS n FROM items i WHERE i.hidden = 0 "
          "AND i.stock_packs > 0 "
          "AND i.id NOT IN (SELECT CAST(json_extract(j.value, '\$.itemId') AS INTEGER) "
          "  FROM pos_tickets t, json_each(t.lines) j "
          "  WHERE t.status = 'completed' "
          "  AND date(substr(t.date_iso, 1, 10)) >= date('now', '-90 day'))",
        )
        .getSingle();
    watch.stop();
    final fast = fastRow.read<int>('n');
    print('FAST dead=$fast in ${watch.elapsedMilliseconds} ms');
    // The screen's number and the ticket lines' own number are one number. If
    // this drifts, one of them is lying to him about what to stop stocking.
    expect(stats.dead, sql);
    expect(fast, sql,
        reason: 'one pass and one subquery per item ask the same '
            'question and have to answer it the same');
    await db.close();
  }, timeout: const Timeout(Duration(minutes: 4)));
}
