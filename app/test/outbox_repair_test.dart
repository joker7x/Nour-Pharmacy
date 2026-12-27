import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/native.dart';
import 'package:pharma_core/pharma_core.dart';

/// A queue written by a build that named things differently must still drain:
/// the record it points at is on this phone, so the row is repaired from the id
/// rather than dropped. A row whose record is gone stays where it is and is
/// counted, because the shopkeeper decides what happens to it.
void main() {
  test('an unreadable name is repaired from the record it points at', () async {
    final dir = Directory.systemTemp.createTempSync('outbox');
    final db = PharmacyDatabase.open(dir.path);
    final store = DriftPharmacyStore(db);

    await store.upsertItem(const Item(
      id: 7,
      itemCode: '7007',
      name: 'أوجمنتين',
      parts: 1,
      salesPrice: Money(8750),
      costPrice: Money(6200),
      stockPacks: 3,
    ));

    // What an obfuscated build wrote: its own renamed identifier.
    await db.customStatement(
      'INSERT INTO sync_outbox (entity, entity_id, action, payload, created_at) '
      "VALUES ('aX', '7', 'bY', '{}', '2026-12-27T10:00:00')",
    );
    // And one pointing at a record that is not on this phone any more.
    await db.customStatement(
      'INSERT INTO sync_outbox (entity, entity_id, action, payload, created_at) '
      "VALUES ('aX', '9999', 'bY', '{}', '2026-12-27T10:01:00')",
    );

    final pending = await store.pendingOutbox();
    expect(pending.length, 1, reason: 'the row with a record behind it drains');
    expect(pending.first.entity, SyncEntity.item);
    expect(pending.first.entityId, '7');
    expect(pending.first.action, SyncAction.upsert);

    // The other one is still there, and the screen can say how many there are.
    expect(await store.unreadableOutboxCount(), 1);
    final rows =
        await db.customSelect('SELECT COUNT(*) AS n FROM sync_outbox').get();
    expect(rows.first.data['n'], 2, reason: 'nothing was deleted');
  });
}
