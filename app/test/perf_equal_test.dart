import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/native.dart';
import 'package:pharmacy_app/data/shop_stats.dart';

void main() {
  test('the stats the screens show, from Dart', () async {
    final dir = Directory.systemTemp.createTempSync('equal');
    File('/tmp/base2.sqlite').copySync('${dir.path}/pharmacy.sqlite');
    final db = PharmacyDatabase.open(dir.path);
    final store = DriftPharmacyStore(db);
    final stats = await ShopStats.load(store);
    print('DART shortages=${stats.shortages} expiring=${stats.expiring} '
        'dead=${stats.dead} items=${stats.items.length} '
        'tickets=${stats.tickets.length} customers=${stats.customers} '
        'vendors=${stats.vendorCount}');
    final tickets = stats.tickets;
    var lines = 0;
    var total = 0;
    for (final t in tickets) {
      lines += t.lines.length;
      total += t.grandTotal.piasters;
    }
    print('DART checksum tickets=${tickets.length} lines=$lines '
        'totalPiasters=$total');
    await db.close();
  }, timeout: const Timeout(Duration(minutes: 5)));
}
