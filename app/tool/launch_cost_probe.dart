import 'dart:io';

import 'dart:ffi' show DynamicLibrary;

import 'package:drift/native.dart';
import 'package:sqlite3/open.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/native.dart';
import 'package:pharmacy_app/data/seed.dart';

/// Not a test of behaviour: a measurement. What each launch step costs on a
/// database the size of his, so the slow launch is answered with a number
/// instead of a guess.
void main() {
  open.overrideFor(
      OperatingSystem.linux, () => DynamicLibrary.open('libsqlite3.so.0'));
  test('what the launch used to cost on his volume', () async {
    final base = File('/tmp/base.sqlite');
    if (!base.existsSync()) {
      print('PROBE no base file');
      return;
    }
    final dir = Directory.systemTemp.createTempSync('probe');
    base.copySync('${dir.path}/pharmacy.sqlite');
    final db = PharmacyDatabase(NativeDatabase(File('${dir.path}/pharmacy.sqlite')));
    final store = DriftPharmacyStore(db);

    final open = Stopwatch()..start();
    final settings = await store.appSettings();
    open.stop();
    print('PROBE appSettings ${open.elapsedMilliseconds}ms '
        'seed.cleared=${settings['seed.cleared']} '
        'stock.v6=${settings['stock.v6']} history=${settings['history.v1']}');

    final onceWatch = Stopwatch()..start();
    await clearSeedOnce(store);
    onceWatch.stop();
    print('PROBE clearSeedOnce (the launch step) '
        '${onceWatch.elapsedMilliseconds}ms');

    final seedWatch = Stopwatch()..start();
    final kept = await clearSeed(store);
    seedWatch.stop();
    print('PROBE clearSeed (only if the demo shelf is there) '
        '${seedWatch.elapsedMilliseconds}ms kept=${kept.length}');

    final stockWatch = Stopwatch()..start();
    final items = await store.allItems();
    stockWatch.stop();
    print('PROBE allItems ${stockWatch.elapsedMilliseconds}ms items=${items.length}');

    final ticketsWatch = Stopwatch()..start();
    final tickets = await store.ticketsBetween('2000-01-01', '2030-01-01');
    ticketsWatch.stop();
    print('PROBE ticketsBetween ${ticketsWatch.elapsedMilliseconds}ms '
        'tickets=${tickets.length}');

    final invoicesWatch = Stopwatch()..start();
    final invoices = await store.purchasesBetween('2000-01-01', '2030-01-01');
    invoicesWatch.stop();
    print('PROBE purchasesBetween ${invoicesWatch.elapsedMilliseconds}ms '
        'invoices=${invoices.length}');

    await db.close();
    dir.deleteSync(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
