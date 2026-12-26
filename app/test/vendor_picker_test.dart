import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/native.dart';
import 'package:pharmacy_app/data/item_search.dart';
import 'package:pharmacy_app/data/vendor_order.dart';
import 'package:pharmacy_app/widgets/common.dart' show todayKey;

/// The picker on a purchase order, on his own suppliers: the warehouse he
/// names has to be found however he spells it, and a supplier he has never
/// bought from yet has to be there to choose.
void main() {
  test('his suppliers are found however the name is typed', () async {
    final dir = Directory.systemTemp.createTempSync('vendors');
    File('/tmp/base2.sqlite').copySync('${dir.path}/pharmacy.sqlite');
    final db = PharmacyDatabase.open(dir.path);
    final store = DriftPharmacyStore(db);
    final vendors = await store.vendors();
    print('VENDORS ${vendors.length}');
    print('SAMPLE ${vendors.take(5).map((v) => v.name).toList()}');

    for (final typed in const ['فارما كان', 'فارماكان', 'فارما', 'ابن سينا']) {
      final needle = foldForSearch(typed);
      final found = [
        for (final v in vendors)
          if (matchesLoose(v.name, needle) ||
              matchesLoose(v.shortname, needle) ||
              matchesLoose(v.telephone, needle))
            v.name
      ];
      print('TYPED "$typed" -> ${found.length} ${found.take(3).toList()}');
    }

    // The one that matters: the warehouse he names, typed without its space.
    final tight = foldForSearch('فارماكان');
    expect(vendors.where((v) => matchesLoose(v.name, tight)).map((v) => v.name),
        contains('فارما كان'),
        reason: 'he types fast and will not remember where the space goes');

    final now = DateTime.now();
    final totals = await store.vendorTotals(
        todayKey(now.subtract(const Duration(days: 30))), todayKey(now));
    final ordered = orderVendorsByActivity(vendors, totals);
    print('ORDERED ${ordered.length} ACTIVE ${activeVendorCount(totals)}');
    expect(ordered.length, vendors.length,
        reason: 'a supplier with no invoices is still choosable');
    await db.close();
  }, timeout: const Timeout(Duration(minutes: 2)));
}
