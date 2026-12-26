// Dumps the shop that ships in the base file as the same JSON the app pushes,
// so the server can be seeded from here instead of from his phone.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharma_core/src/db/database.dart';
import 'package:pharma_core/src/store/drift_store.dart';

Future<void> main() async {
  test('dump the shipped shop as the app pushes it', () async {
  const dir = '/tmp/basecopy';
  final out = File('/tmp/seed.jsonl').openWrite();
  final db = PharmacyDatabase.open(dir);
  final store = DriftPharmacyStore(db);

  void line(String entity, String id, int rev, Object payload, String at) {
    out.writeln(jsonEncode({
      'entity': entity,
      'entityId': id,
      'rev': rev,
      'at': at,
      'payload': payload,
    }));
  }

  final items = await store.allItems();
  for (final item in items) {
    line('item', '${item.id}', item.rev, item.toJson(),
        item.updatedAt ?? DateTime.now().toIso8601String());
  }
  stderr.writeln('items ${items.length}');

  final vendors = await store.vendors();
  for (final vendor in vendors) {
    line('vendor', '${vendor.id}', 1, vendor.toJson(),
        DateTime.now().toIso8601String());
  }
  stderr.writeln('vendors ${vendors.length}');

  int offset = 0;
  const int page = 500;
  int tickets = 0;
  while (true) {
    final rows = await store.ticketsMatching(limit: page, offset: offset);
    if (rows.isEmpty) break;
    for (final ticket in rows) {
      line('ticket', ticket.id, 1, ticket.toJson(), ticket.createdAt);
    }
    tickets = tickets + (rows.length as int);
    offset = offset + (rows.length as int);
    if (tickets % 5000 == 0) stderr.writeln('tickets $tickets');
  }
  stderr.writeln('tickets ${tickets}');

  offset = 0;
  int purchases = 0;
  while (true) {
    final rows = await store.purchasesMatching(limit: page, offset: offset);
    if (rows.isEmpty) break;
    for (final purchase in rows) {
      line('purchase', purchase.id, 1, purchase.toJson(), purchase.invoiceDate);
    }
    purchases = purchases + rows.length as int;
    offset = offset + (rows.length as int);
  }
  stderr.writeln('purchases ${purchases}');
  await out.close();
  await db.close();
  }, timeout: const Timeout(Duration(minutes: 5)));
}
