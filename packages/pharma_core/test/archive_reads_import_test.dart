import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:pharma_core/native.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

import 'sqlite_setup.dart';

/// The archive reads purchases back out of the table the import wrote them to.
/// This is that path, on real SQLite: import the export, then ask for the
/// purchases the way the archive screen asks for them.
void main() {
  useSystemSqlite();

  final file = File('../../app/assets/pharmafly-history-v2.tsv.gz');
  if (!file.existsSync()) {
    test('the export is on this box', () => markTestSkipped('no export'));
    return;
  }

  Stream<String> chunks() async* {
    final bytes = file.openSync().readSync(file.lengthSync());
    final text = utf8.decode(gzip.decode(bytes));
    const size = 65536;
    for (var i = 0; i < text.length; i += size) {
      yield text.substring(i, i + size > text.length ? text.length : i + size);
    }
  }

  test('what the import wrote is what the archive reads', () async {
    final db = PharmacyDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final store = DriftPharmacyStore(db);

    final result =
        await PharmaFlyImporter(store: store, items: const []).run(chunks());
    expect(result.purchases, 1718);
    expect(await store.purchaseCount(), 1718,
        reason: 'the rows are in the table');

    final between =
        await store.purchasesBetween('2000-01-01', '2030-12-31');
    // ignore: avoid_print
    print('ARCHIVE rows=${between.length} '
        'total=${between.fold<Money>(Money.zero, (sum, i) => sum + i.grandTotal).plain}');

    final first = await store.purchasesBetween('2024-08-22', '2024-08-22');
    // ignore: avoid_print
    print('ARCHIVE day=${first.length} '
        'code=${first.isEmpty ? '-' : first.first.invoiceCode} '
        'date=${first.isEmpty ? '-' : first.first.invoiceDate}');

    expect(between.length, 1718,
        reason: 'the archive must open on all of them, with no filter');
  });
}
