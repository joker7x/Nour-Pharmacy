import 'dart:ffi';
import 'dart:io';

// ignore: depend_on_referenced_packages
import 'package:sqlite3/open.dart';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/native.dart';
import 'package:pharmacy_app/data/history_import.dart';
import 'package:pharmacy_app/data/seed.dart';

/// Builds the database that ships inside the APK: his shelf and his whole
/// history, resolved at build time, so a first run is a file copy instead of
/// 49,250 inserts.
///
/// Run it with `flutter test tool/build_seed_db.dart` from the app folder. It
/// writes `assets/pharmacy-base.sqlite.gz`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  open.overrideFor(OperatingSystem.linux,
      () => DynamicLibrary.open('libsqlite3.so.0'));

  test('builds the seed database', () async {
    final path = '/tmp/pharmacy-base.sqlite';
    final file = File(path);
    if (file.existsSync()) file.deleteSync();

    final db = PharmacyDatabase(NativeDatabase(file));
    final store = DriftPharmacyStore(db);

    final stockWatch = Stopwatch()..start();
    await loadStock(store);
    stockWatch.stop();

    final importWatch = Stopwatch()..start();
    await importHistory(store);
    importWatch.stop();

    final items = await store.allItems();
    final tickets = await store.ticketCount();
    final purchases = await store.purchaseCount();

    await db.customStatement('PRAGMA wal_checkpoint(TRUNCATE)');
    await db.customStatement('VACUUM');
    await db.close();

    final raw = File(path).readAsBytesSync();
    final gz = gzip.encode(raw);
    File('assets/pharmacy-base.sqlite.gz').writeAsBytesSync(gz);

    // ignore: avoid_print
    print('SEED items=${items.length} tickets=$tickets purchases=$purchases '
        'stock=${stockWatch.elapsedMilliseconds}ms '
        'import=${importWatch.elapsedMilliseconds}ms '
        'raw=${(raw.length / 1048576).toStringAsFixed(1)}MB '
        'gz=${(gz.length / 1048576).toStringAsFixed(1)}MB');

    expect(tickets, greaterThan(40000));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
