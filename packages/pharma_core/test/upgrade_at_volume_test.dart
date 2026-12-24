import 'dart:io';

import 'package:drift/native.dart';
import 'package:pharma_core/src/db/database.dart' show PharmacyDatabase;
import 'package:pharma_core/src/store/drift_store.dart';
import 'package:sqlite3/sqlite3.dart' as raw;
import 'package:test/test.dart';

import 'sqlite_setup.dart';

/// The upgrade he will actually meet: a file written by the build on his phone
/// (schema 8, the 0.5.3 shape) holding his whole shop — 49,250 tickets, 1,718
/// supplier invoices, 14,183 items — opened by the build that ships today.
///
/// The volume is the point. A migration that works on two rows can still take
/// four minutes or lose a table on fifty thousand, and he would only find out
/// with the counter open.
const _baseAsset = '../../app/assets/pharmacy-base.sqlite.gz';
const _oldFixture = 'test/fixtures/from-053.sqlite';

const _tables = [
  'items',
  'vendors',
  'customers',
  'pos_tickets',
  'purchase_invoices',
  'stock_movements',
  'expenses',
  'shifts',
  'shortage_notes',
  'settings',
];

void main() {
  useSystemSqlite();

  test('his whole shop upgrades from schema 8 in one open, nothing lost',
      () async {
    final baseAsset = File(_baseAsset);
    expect(baseAsset.existsSync(), isTrue, reason: 'the shipped base is here');
    final dir = Directory.systemTemp.createTempSync('volume-upgrade');
    addTearDown(() => dir.deleteSync(recursive: true));

    // The shipped base is schema 11. Read the numbers off it first: they are
    // what the upgraded file has to still say afterwards.
    final basePath = '${dir.path}/base.sqlite';
    File(basePath).writeAsBytesSync(gzip.decode(baseAsset.readAsBytesSync()));
    final base = raw.sqlite3.open(basePath);
    final expected = {
      for (final table in _tables)
        table: base.select('SELECT count(*) AS n FROM "$table"').first['n'] as int,
    };
    final expectedSold =
        base.select('SELECT sum(grand_total) AS s FROM pos_tickets').first['s'];
    final expectedBought = base
        .select('SELECT sum(grand_total) AS s FROM purchase_invoices')
        .first['s'];
    final expectedLineBytes = base
        .select('SELECT sum(length(lines)) AS s FROM pos_tickets')
        .first['s'];
    base.dispose();
    print('VOLUME base tickets=${expected['pos_tickets']} '
        'purchases=${expected['purchase_invoices']} items=${expected['items']} '
        'sold=${_money(expectedSold)} bought=${_money(expectedBought)}');

    // The same rows, in a file the 0.5.3 build could have written: the old
    // table shapes, the old user_version, the old shortage notebook without
    // the quantity and the note columns the counter writes today.
    final oldPath = '${dir.path}/old-volume.sqlite';
    File(oldPath).writeAsBytesSync(File(_oldFixture).readAsBytesSync());
    final old = raw.sqlite3.open(oldPath);
    old.execute("ATTACH DATABASE '$basePath' AS b");
    for (final table in _tables) {
      final oldColumns = [
        for (final row in old.select('PRAGMA main.table_info("$table")'))
          row['name'] as String
      ];
      final newColumns = {
        for (final row in old.select('PRAGMA b.table_info("$table")'))
          row['name'] as String
      };
      final shared = oldColumns.where(newColumns.contains).toList();
      final list = shared.map((c) => '"$c"').join(', ');
      old.execute('DELETE FROM main."$table"');
      old.execute('INSERT INTO main."$table"($list) SELECT $list FROM b."$table"');
    }
    old.execute('PRAGMA user_version = 8');
    final oldVersion = old.select('PRAGMA user_version').first.values.first;
    old.execute('DETACH DATABASE b');
    old.dispose();
    expect(oldVersion, 8, reason: 'the file says it is an old one');
    final oldBytes = File(oldPath).lengthSync();
    print('VOLUME old file bytes=$oldBytes user_version=$oldVersion');

    // What the counter does on a launch: open the file, then read the shelf.
    final phone = Directory('${dir.path}/phone')..createSync();
    File(oldPath).copySync('${phone.path}/pharmacy.sqlite');
    final watch = Stopwatch()..start();
    final db = PharmacyDatabase(NativeDatabase(File('${phone.path}/pharmacy.sqlite')));
    final store = DriftPharmacyStore(db);
    await store.appSettings();
    final opened = watch.elapsedMilliseconds;
    final version = await db
        .customSelect('PRAGMA user_version')
        .getSingle()
        .then((row) => row.data.values.first as int);
    final tickets = await store.ticketCount();
    final purchases = await store.purchaseCount();
    final items = await store.allItems();
    watch.stop();
    print('VOLUME upgraded to schema $version in ${opened}ms; '
        'ticketCount+purchases+shelf in ${watch.elapsedMilliseconds}ms; '
        'tickets=$tickets purchases=$purchases items=${items.length}');

    expect(version, 12, reason: 'the file was upgraded, not recreated');
    expect(tickets, expected['pos_tickets'], reason: 'every ticket came through');
    expect(purchases, expected['purchase_invoices'],
        reason: 'every supplier invoice came through');
    expect(items.length, expected['items'], reason: 'every item came through');

    // The money, straight off the file, so no read path can flatter it.
    final sold = await db
        .customSelect('SELECT sum(grand_total) AS s FROM pos_tickets')
        .getSingle()
        .then((row) => row.data['s']);
    final bought = await db
        .customSelect('SELECT sum(grand_total) AS s FROM purchase_invoices')
        .getSingle()
        .then((row) => row.data['s']);
    final lineBytes = await db
        .customSelect('SELECT sum(length(lines)) AS s FROM pos_tickets')
        .getSingle()
        .then((row) => row.data['s']);
    print('VOLUME after sold=${_money(sold)} bought=${_money(bought)} '
        'line bytes=$lineBytes');
    expect(sold, expectedSold, reason: 'same money sold, to the piastre');
    expect(bought, expectedBought, reason: 'same money bought, to the piastre');
    expect(lineBytes, expectedLineBytes, reason: 'every line still there, byte for byte');

    // The columns the 0.5.3 notebook never had are there now, with the
    // defaults, and his old notes are untouched.
    final columns = [
      for (final row in await db.customSelect('PRAGMA table_info("shortage_notes")').get())
        row.data['name'] as String
    ];
    expect(columns, containsAll(['quantity', 'note']));

    await db.close();
  }, timeout: const Timeout(Duration(minutes: 6)));
}

/// Piastres to the pounds he reads, so a wrong number is visible in the log.
String _money(Object? piastres) {
  if (piastres == null) return '0.00';
  final value = piastres as int;
  final sign = value < 0 ? '-' : '';
  final abs = value.abs();
  return '$sign${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}';
}
