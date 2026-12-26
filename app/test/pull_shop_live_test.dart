import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/native.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_engine.dart';

/// His own shop, all 49,257 tickets, coming down into a real sqlite file.
/// The number this prints is the one to quote: the network, the parsing and
/// the writes, together.
void main() {
  test('his whole shop comes down into a real database', () async {
    final token = File('/tmp/measure_token.txt').readAsStringSync().trim();
    final dir = Directory.systemTemp.createTempSync('shop-pull');
    final db = PharmacyDatabase.open(dir.path);
    final store = DriftPharmacyStore(db);
    await store.setSyncValue(SyncEngine.tokenKey, token);

    final watch = Stopwatch()..start();
    var last = -5000;
    final result =
        await SyncEngine(store, SyncClient()).pullHistory(onProgress: (what, done, total) {
      final ms = watch.elapsedMilliseconds;
      if (ms - last >= 5000) {
        last = ms;
        print('  $what $done/$total at ${ms}ms');
      }
    });
    final ms = watch.elapsedMilliseconds;
    final summary = await SyncEngine(store, SyncClient()).summary();
    print('SHOP items=${result.items} tickets=${result.tickets} '
        'purchases=${result.purchases} in ${ms}ms');
    print('SHOP tickets/s = ${(result.tickets * 1000 / ms).round()}');
    print('SERVER SAYS $summary');
    print('DB FILE ${dir.path}/pharmacy.sqlite '
        '${File('${dir.path}/pharmacy.sqlite').lengthSync()} bytes');
    await db.close();
    expect(result.tickets, greaterThan(0));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
