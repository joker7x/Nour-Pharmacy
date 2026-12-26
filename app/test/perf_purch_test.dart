import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/native.dart';
void main() {
  test('purchases between', () async {
    final dir = Directory.systemTemp.createTempSync('pur');
    File('/tmp/base2.sqlite').copySync('${dir.path}/pharmacy.sqlite');
    final db = PharmacyDatabase.open(dir.path);
    final store = DriftPharmacyStore(db);
    final t = Stopwatch()..start();
    final rows = await store.purchasesBetween('2025-01-01', '2026-12-31');
    print('purchases ${rows.length}: ${t.elapsedMilliseconds} ms');
    await db.close();
  }, timeout: const Timeout(Duration(minutes: 4)));
}
