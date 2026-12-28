import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/native.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/features/more/merge_plan_io.dart';

/// The merge may move off the drawing thread, but the numbers it lands on may
/// not move by one: the same file and the same shelf are planned both ways and
/// compared field by field.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('off the thread gives the same plan as on it', () async {
    const path = '/downloads/druglist-a41dbc4c-08098050.csv';
    final db = PharmacyDatabase.open('/tmp/shotdb');
    final store = DriftPharmacyStore(db);
    final items = await store.allItems();
    await db.close();

    final here = planDrugListMerge(
        items, parseDrugList(File(path).readAsStringSync()));
    final there = await planMergeOffThread(path, items);

    print('HERE rows=${here.rowsRead} code=${here.matchedByBarcode} '
        'name=${here.matchedByName} amb=${here.ambiguous} '
        'un=${here.unmatchedItems} touched=${here.itemsTouched} '
        'fields=${here.fieldsFilled}');
    print('THERE rows=${there.rowsRead} code=${there.matchedByBarcode} '
        'name=${there.matchedByName} amb=${there.ambiguous} '
        'un=${there.unmatchedItems} touched=${there.itemsTouched} '
        'fields=${there.fieldsFilled}');

    expect(there.rowsRead, here.rowsRead);
    expect(there.matchedByBarcode, here.matchedByBarcode);
    expect(there.matchedByName, here.matchedByName);
    expect(there.ambiguous, here.ambiguous);
    expect(there.unmatchedItems, here.unmatchedItems);
    expect(there.itemsTouched, here.itemsTouched);
    expect(there.fieldsFilled, here.fieldsFilled);
    expect(there.byField, here.byField);
    // And the plan is the same plan, item by item, not just the same totals.
    expect(there.fills.length, here.fills.length);
    for (var i = 0; i < here.fills.length; i++) {
      expect(there.fills[i].itemId, here.fills[i].itemId);
      expect(there.fills[i].rowLine, here.fills[i].rowLine);
      expect(there.fills[i].fields, here.fills[i].fields);
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
