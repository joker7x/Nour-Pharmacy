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
    // The archive totals every ticket it lists: 48,167 cash sales of
    // 6,205,662.50 less 1,083 returns of 85,137.60. The import's own figure is
    // the cash side alone, so the two differ by exactly the returns.
    expect(summary.total, Money.parse('6120524.90'));

    final page = await store.ticketsMatching(limit: 200);
    expect(page, hasLength(200), reason: 'a page, not the whole archive');
    expect(page.first.ticketNumber.compareTo(page.last.ticketNumber),
        greaterThan(0),
        reason: 'newest first');

    // One day, the last day he sold on: every row on it is that day.
    final day = await store.ticketsMatching(from: '2026-11-22', to: '2026-11-22');
    expect(day, isNotEmpty);
    expect(day.every((t) => t.date == '22/11/2026'), isTrue);

    // The supplier side opens the same way.
    final purchases = await store.purchasesSummary();
    // ignore: avoid_print
    print('ARCHIVE purchases=${purchases.count} total=${purchases.total.plain}');
    expect(purchases.count, 1718);
    expect(purchases.total, Money.parse('4726959.64'));

    // Searching an item name finds the tickets that carried it, and the
    // summary counts exactly those.
    final name = page.first.lines.first.name;
    final byItem = await store.ticketsMatching(query: name, limit: 50);
    final itemSummary = await store.ticketsSummary(query: name);
    // ignore: avoid_print
    print('ARCHIVE item=$name matches=${itemSummary.count}');
    expect(byItem, isNotEmpty);
    expect(itemSummary.count, greaterThanOrEqualTo(byItem.length));

    // And one item's own history comes back as tickets that carry it.
    final itemId = page.first.lines.first.itemId;
    final withItem = await store.ticketsWithItem(itemId);
    expect(withItem, isNotEmpty);
    expect(withItem.every((t) => t.lines.any((l) => l.itemId == itemId)), isTrue);
  });
}
