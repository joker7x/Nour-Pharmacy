import 'dart:io';

import 'package:drift/native.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharma_core/src/db/database.dart';
import 'package:pharma_core/src/store/drift_store.dart';
import 'package:sqlite3/sqlite3.dart' as s3;
import 'package:test/test.dart';

import 'sqlite_setup.dart';

/// The gate the return column was held to: a database written before the
/// column existed, opened by the build that has it, with the returns already
/// in it still listed, and a new return naming the ticket it came from.
void main() {
  test('a pre-column database keeps its returns and names the next one',
      () async {
    useSystemSqlite();
    final dir = Directory.systemTemp.createTempSync('schema12');
    final path = '${dir.path}/pharmacy.sqlite';
    File('test/fixtures/from-053.sqlite').copySync(path);

    // Written by a build that never had the column: a return with no ticket
    // named on it, exactly as the old one saved it.
    final raw = s3.sqlite3.open(path);
    final columns = raw
        .select('PRAGMA table_info(pos_tickets)')
        .map((row) => row['name'] as String)
        .toSet();
    print('SCHEMA12 before: has column=${columns.contains('original_ticket_id')} '
        'version=${raw.select('PRAGMA user_version').first.values.first}');
    expect(columns.contains('original_ticket_id'), isFalse,
        reason: 'the file is older than the column');
    raw.execute('''
      INSERT INTO pos_tickets
        (id, ticket_number, date, time, type, cashier, shift_id,
         subtotal, discount, grand_total, paid_amount, change_amount,
         payment_method, status, lines, created_at, rev)
      VALUES
        ('old-return-1', '900002', '18/12/2026', '11:05', 'return', 'محمد', 1,
         8750, 0, 8750, 8750, 0, 'cash', 'completed', '[]',
         '2026-12-18T11:05:00.000', 1)
    ''');
    raw.dispose();

    // Opened by the build that has the column.
    final db = PharmacyDatabase(NativeDatabase(File(path)));
    final store = DriftPharmacyStore(db);
    final version = (await db.customSelect('PRAGMA user_version').getSingle())
        .data
        .values
        .first as int;
    final after = await db
        .customSelect('PRAGMA table_info(pos_tickets)')
        .map((row) => row.data['name'] as String)
        .get();
    print('SCHEMA12 after: version=$version column=${after.contains('original_ticket_id')}');
    expect(version, 12);
    expect(after.contains('original_ticket_id'), isTrue);

    // Its returns are still listed, and the old one simply has no ticket
    // named on it.
    final day = await store.ticketsBetween('18/12/2026', '18/12/2026');
    final returns = day.where((t) => t.type == 'return').toList();
    print('SCHEMA12 returns=${returns.map((t) => '${t.ticketNumber}:${t.originalTicketId}')}');
    expect(returns.map((t) => t.id), contains('old-return-1'));
    expect(returns.first.originalTicketId, isNull);

    // And a return written now names the ticket it came from.
    final back = await ReturnSale(store: store)('typed-1');
    print('SCHEMA12 new return=${back.ticketNumber} names=${back.originalTicketId}');
    expect(back.type, 'return');
    expect(back.originalTicketId, 'typed-1');
    final again = await store.returnsForTicket('typed-1');
    expect(again.map((t) => t.id), contains(back.id));
    await db.close();
  });
}
