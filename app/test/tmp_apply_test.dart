import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/native.dart';
import 'package:pharma_core/pharma_core.dart';

int stockValue(List<Item> items, {required bool cost}) => items.fold<int>(
    0, (n, i) => n + (cost ? i.costPrice.piasters : i.salesPrice.piasters) * i.stripsOnHand);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the strict merge on a copy of his shelf', () async {
    final db = PharmacyDatabase.open('/tmp/applydb');
    final store = DriftPharmacyStore(db);
    final before = await store.allItems();
    final rows = parseDrugList(
        File('/downloads/druglist-ad09c002-e4d38b4d.csv').readAsStringSync());

    print('BEFORE items=${before.length} stockCost=${stockValue(before, cost: true)} '
        'stockSales=${stockValue(before, cost: false)}');

    final plan = planSmartMerge(before, rows, strictness: MergeStrictness.strict);
    final outcome = applySmartMerge(before, plan);
    print('PLAN filled=${outcome.filledItems} barcodes=${outcome.barcodesAdded} '
        'pricesRaised=${outcome.pricesRaised} review=${outcome.reviewMarked} '
        'changed=${outcome.changed.length}');

    var i = 0;
    for (final item in outcome.changed) {
      await store.upsertItem(item);
      i++;
      if (i % 250 == 0) await Future<void>.delayed(Duration.zero);
    }

    final after = await store.allItems();
    final byId = {for (final a in after) a.id: a};
    var qtyChanged = 0;
    var costChanged = 0;
    var codeChanged = 0;
    var packsChanged = 0;
    for (final b in before) {
      final a = byId[b.id]!;
      if (a.stockPacks != b.stockPacks || a.stockUnits != b.stockUnits) qtyChanged++;
      if (a.costPrice != b.costPrice) costChanged++;
      if (a.itemCode != b.itemCode) codeChanged++;
      if (a.parts != b.parts) packsChanged++;
    }
    final marked = after.where((a) => isReviewMark(a.matchState)).length;
    print('AFTER items=${after.length} stockCost=${stockValue(after, cost: true)} '
        'stockSales=${stockValue(after, cost: false)}');
    print('GUARANTEE qtyChanged=$qtyChanged costChanged=$costChanged '
        'codeChanged=$codeChanged partsChanged=$packsChanged reviewMarks=$marked');

    // Second pass: the same file again must write nothing.
    final plan2 = planSmartMerge(after, rows, strictness: MergeStrictness.strict);
    final outcome2 = applySmartMerge(after, plan2);
    print('SECOND PASS filled=${outcome2.filledItems} pricesRaised=${outcome2.pricesRaised} '
        'barcodes=${outcome2.barcodesAdded} review=${outcome2.reviewMarked} '
        'changed=${outcome2.changed.length}');
    await db.close();
  }, timeout: const Timeout(Duration(minutes: 10)));
}
