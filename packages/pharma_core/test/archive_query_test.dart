import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:pharma_core/native.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

import 'sqlite_setup.dart';

/// The archive as the screen asks for it: no dates, no filter, everything he
/// imported. The numbers here are his own, so a wrong count is a wrong screen.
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

  test('no dates means every invoice, not none', () async {
    final db = PharmacyDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final store = DriftPharmacyStore(db);
    await PharmaFlyImporter(store: store, items: const []).run(chunks());

    final summary = await store.ticketsSummary();
    // ignore: avoid_print
    print('ARCHIVE tickets=${summary.count} total=${summary.total.plain}');
    expect(summary.count, 49250);
    expect(summary.total, Money.parse('6205662.50'));

    final page = await store.ticketsMatching(limit: 200);
    expect(page, hasLength(200), reason: 'a page, not the whole archive');
    expect(page.first.ticketNumber.compareTo(page.last.ticketNumber),
        greaterThan(0),
        reason: 'newest first');

    // A day that he knows: three tickets on it.
    final day = await store.ticketsMatching(from: '2024-08-22', to: '2024-08-22');
    expect(day, isNotEmpty);
    expect(
        day.every((t) => t.date.endsWith('22/08/2024') || t.date == '22/08/2024'),
        isTrue);

    // The supplier side opens the same way.
    final purchases = await store.purchasesSummary();
    // ignore: avoid_print
    print('ARCHIVE purchases=${purchases.count} total=${purchases.total.plain}');
    expect(purchases.count, 1718);
    expect(purchases.total, Money.parse('4726959.64'));

    // Searching an item finds the tickets that carried it, and the summary
    // counts exactly those.
    final item = (await store.allItems()).first;
    final byItem = await store.ticketsMatching(query: item.name, limit: 50);
    final itemSummary = await store.ticketsSummary(query: item.name);
    // ignore: avoid_print
    print('ARCHIVE item=${item.name} matches=${itemSummary.count}');
    expect(byItem, isNotEmpty);
    expect(itemSummary.count, greaterThanOrEqualTo(byItem.length));

    final withItem = await store.ticketsWithItem(item.id);
    expect(withItem, isNotEmpty);
    expect(withItem.every((t) => t.lines.any((l) => l.itemId == item.id)), isTrue);
  });
}
