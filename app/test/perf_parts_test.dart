import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/native.dart';

void main() {
  test('which part of the stats load costs what', () async {
    final dir = Directory.systemTemp.createTempSync('parts');
    File('/tmp/base2.sqlite').copySync('${dir.path}/pharmacy.sqlite');
    final db = PharmacyDatabase.open(dir.path);
    final store = DriftPharmacyStore(db);
    await store.appSettings();

    final t1 = Stopwatch()..start();
    final items = await store.allItems();
    print('items ${items.length}: ${t1.elapsedMilliseconds} ms');

    final t2 = Stopwatch()..start();
    final tickets = await store.ticketsBetween('2026-08-28', '2026-12-26');
    print('tickets 120d ${tickets.length}: ${t2.elapsedMilliseconds} ms');

    final t3 = Stopwatch()..start();
    final moved = await store.movedItemIds();
    print('moved ids ${moved.length}: ${t3.elapsedMilliseconds} ms');

    final t4 = Stopwatch()..start();
    final today = await store.ticketsForDate('2026-12-26');
    print('today ${today.length}: ${t4.elapsedMilliseconds} ms');

    final t5 = Stopwatch()..start();
    final vendors = await store.vendors();
    final customers = await store.customers();
    print('vendors ${vendors.length} customers ${customers.length}: '
        '${t5.elapsedMilliseconds} ms');
    await db.close();
  }, timeout: const Timeout(Duration(minutes: 5)));
}
