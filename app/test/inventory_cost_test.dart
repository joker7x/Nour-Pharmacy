import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/native.dart';
import 'package:pharmacy_app/data/stock_value.dart';

/// What one build of the inventory screen costs on his own shelf: the sort and
/// the stock total, which are the two things that touch every row.
void main() {
  test('sort and stock value over his shelf', () async {
    final dir = Directory.systemTemp.createTempSync('inv');
    File('/tmp/base2.sqlite').copySync('${dir.path}/pharmacy.sqlite');
    final db = PharmacyDatabase.open(dir.path);
    final store = DriftPharmacyStore(db);
    final items = await store.allItems();
    final moved = await store.movedItemIds();

    int rankOf(dynamic item) {
      final state = item.matchState;
      if (state == null) return 99;
      return state.hashCode;
    }

    final t1 = Stopwatch()..start();
    final ranks = <int, int>{for (final i in items) i.id: rankOf(i)};
    final names = <int, String>{for (final i in items) i.id: i.name.toLowerCase()};
    final copy = [...items]
      ..sort((a, b) {
        final r = (ranks[a.id] ?? 0).compareTo(ranks[b.id] ?? 0);
        return r != 0 ? r : (names[a.id] ?? '').compareTo(names[b.id] ?? '');
      });
    print('SORT with ranks kept: ${t1.elapsedMilliseconds} ms (${copy.length} rows)');

    final t2 = Stopwatch()..start();
    final value = stockValue(items);
    final cost = stockValue(items, atCost: true);
    print('STOCK VALUE both totals: ${t2.elapsedMilliseconds} ms '
        '(${value.grouped} sale / ${cost.grouped} cost)');
    await db.close();
  }, timeout: const Timeout(Duration(minutes: 4)));
}
