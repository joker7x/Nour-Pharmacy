import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharma_core/src/db/database.dart';
import 'package:pharma_core/src/store/drift_store.dart';
import 'package:test/test.dart';

import 'sqlite_setup.dart';

/// How long his 49,250 tickets actually take to land in a real file database.
void main() {
  test('the whole import, timed', () async {
    useSystemSqlite();
    final payload = File('../../app/assets/pharmafly-history-v2.tsv.gz');
    if (!payload.existsSync()) {
      markTestSkipped('no payload');
      return;
    }
    final dir = Directory.systemTemp.createTempSync('speed');
    final db = PharmacyDatabase(NativeDatabase(File('${dir.path}/p.sqlite')));
    final store = DriftPharmacyStore(db);

    Stream<String> chunks() async* {
      final text = utf8.decode(gzip.decode(payload.readAsBytesSync()));
      const size = 65536;
      for (var i = 0; i < text.length; i += size) {
        yield text.substring(i, i + size > text.length ? text.length : i + size);
      }
    }

    final watch = Stopwatch()..start();
    final result =
        await PharmaFlyImporter(store: store, items: const []).run(chunks());
    watch.stop();
    // ignore: avoid_print
    print('SPEED first run ${watch.elapsedMilliseconds} ms '
        'tickets=${result.tickets} purchases=${result.purchases} '
        'sales=${result.salesTotal.plain}');

    final again = Stopwatch()..start();
    final second =
        await PharmaFlyImporter(store: store, items: const []).run(chunks());
    again.stop();
    // ignore: avoid_print
    print('SPEED second run ${again.elapsedMilliseconds} ms '
        'duplicates=${second.duplicateRows}');

    await db.close();
    dir.deleteSync(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
