import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharma_core/src/db/database.dart';
import 'package:pharma_core/src/store/drift_store.dart';
import 'package:test/test.dart';

import 'sqlite_setup.dart';

/// The build he has on his phone writes schema 8. This opens a database made by
/// that build, with his own typed rows in it, and checks the upgrade to 10 keeps
/// every one of them: no uninstall, no clearing data, nothing re-entered.
void main() {
  test('a 0.5.3 database upgrades in place with his rows untouched', () async {
    useSystemSqlite();
    final source = File('test/fixtures/from-053.sqlite');
    expect(source.existsSync(), isTrue, reason: 'the 0.5.3 fixture is here');
    final dir = Directory.systemTemp.createTempSync('upgrade053');
    final path = '${dir.path}/pharmacy.sqlite';
    source.copySync(path);

    final db = PharmacyDatabase(NativeDatabase(File(path)));
    final store = DriftPharmacyStore(db);

    final version = await db
        .customSelect('PRAGMA user_version')
        .getSingle()
        .then((row) => row.data.values.first as int);
    expect(version, 12, reason: 'the file was upgraded, not recreated');

    final items = await store.allItems();
    expect(items.map((i) => i.itemCode).toSet(), containsAll(['HIS-1', 'HIS-2']));
    final first = items.firstWhere((i) => i.itemCode == 'HIS-1');
    expect(first.name, 'أوجمنتين 1 جم');
    expect(first.stockPacks, 12);
    expect(first.stockUnits, 3);
    expect(first.parts, 2);
    expect(first.salesPrice.plain, '87.50');
    expect(first.expiryDate, '2027-09-30');

    final ticket = await store.ticketById('typed-1');
    expect(ticket, isNotNull, reason: 'the ticket he typed survived');
    expect(ticket!.ticketNumber, '900001');
    expect(ticket.date, '18/12/2026');
    expect(ticket.grandTotal.plain, '87.50');
    expect(ticket.lines, hasLength(1));

    // The sortable day is built from the printed one by the upgrade itself.
    final day = await db.customSelect(
        "SELECT date_iso FROM pos_tickets WHERE id = 'typed-1'").getSingle();
    expect(day.data['date_iso'], '2026-12-18');
    final purchaseDay = await db.customSelect(
        "SELECT date_iso FROM purchase_invoices WHERE id = 'typed-p1'")
        .getSingle();
    expect(purchaseDay.data['date_iso'], '2026-12-17');

    // And the pages that read by that day now find them.
    final found = await store.ticketsBetween('18/12/2026', '18/12/2026');
    expect(found.map((t) => t.id), contains('typed-1'));
    final purchases =
        await store.purchasesBetween('17/12/2026', '17/12/2026');
    expect(purchases.map((p) => p.id), contains('typed-p1'));
    expect(purchases.first.lines.first.expiryDate, '2028-01');

    expect(await store.stockMovementCount(), 1);
    expect((await store.appSettings())['seed.v1'], 'done');

    // Writing still works on the upgraded file, and numbering continues.
    expect(await store.ticketCount(), 1);
    final next = await store.nextTicketNumber('18/12/2026');
    expect(next, greaterThan(900001), reason: 'numbering continues from his');

    await db.close();
    dir.deleteSync(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('his history imports on top of the upgraded file without touching it',
      () async {
    useSystemSqlite();
    final source = File('test/fixtures/from-053.sqlite');
    final payload = File('../../app/assets/pharmafly-history-v2.tsv.gz');
    if (!payload.existsSync()) {
      markTestSkipped('the payload is not on this box');
      return;
    }
    final dir = Directory.systemTemp.createTempSync('upgrade053import');
    final path = '${dir.path}/pharmacy.sqlite';
    source.copySync(path);

    final db = PharmacyDatabase(NativeDatabase(File(path)));
    final store = DriftPharmacyStore(db);
    // The catalog is empty here on purpose: unmatched lines must still be kept.
    final chunks = () async* {
      final text = utf8.decode(gzip.decode(payload.readAsBytesSync()));
      const size = 65536;
      for (var i = 0; i < text.length; i += size) {
        yield text.substring(i, i + size > text.length ? text.length : i + size);
      }
    }();
    final result =
        await PharmaFlyImporter(store: store, items: const []).run(chunks);
    expect(result.tickets, 49250);
    expect(result.salesTotal.plain, '6205662.50');

    final totals = await store.importTotals();
    expect(totals.tickets, 49251, reason: 'his own ticket is still there');
    expect((await store.ticketById('typed-1'))!.grandTotal.plain, '87.50');
    final item = (await store.allItems())
        .firstWhere((i) => i.itemCode == 'HIS-1');
    expect(item.stockPacks, 12, reason: 'the import moves no stock');
    expect(await store.stockMovementCount(), 1);

    await db.close();
    dir.deleteSync(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
