import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/native.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_engine.dart';

/// The whole shop in one request, into a real sqlite file: the number that
/// matters is from the first byte asked for to the last row written.
void main() {
  test('his whole shop arrives as one snapshot', () async {
    final token = File('/tmp/measure_token.txt').readAsStringSync().trim();
    final dir = Directory.systemTemp.createTempSync('shop-snap');
    final db = PharmacyDatabase.open(dir.path);
    final store = DriftPharmacyStore(db);
    await store.setSyncValue(SyncEngine.tokenKey, token);

    final watch = Stopwatch()..start();
    var last = -5000;
    var lastBytes = 0;
    final result = await SyncEngine(store, SyncClient()).pullHistory(
      onProgress: (what, done, total) {
        final ms = watch.elapsedMilliseconds;
        if (ms - last >= 5000) {
          last = ms;
          print('  $what $done/$total at ${ms}ms');
        }
      },
      onBytes: (bytes) => lastBytes = bytes,
    );
    final ms = watch.elapsedMilliseconds;
    final summary = await SyncEngine(store, SyncClient()).summary();
    print('SNAP items=${result.items} tickets=${result.tickets} '
        'purchases=${result.purchases} in ${ms}ms, '
        '${lastBytes ~/ 1024} KB on the wire');
    print('SNAP tickets/s = ${(result.tickets * 1000 / ms).round()}');
    print('SERVER SAYS $summary');
    print('DB FILE ${File('${dir.path}/pharmacy.sqlite').lengthSync()} bytes');
    await db.close();
    expect(result.tickets, 49257);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
