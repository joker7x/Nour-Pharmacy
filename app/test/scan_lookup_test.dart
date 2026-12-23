import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/scan_lookup.dart';

/// A label printed here has to find its item when it is scanned back: the
/// box's own barcode, his numeric code, and the leading zero that Interleaved
/// 2 of 5 adds to an odd count of digits.
void main() {
  final store = MemoryPharmacyStore(items: [
    Item(
      id: 1,
      itemCode: '6224000437435',
      name: 'AVETRIX 100GM GEL',
      parts: 1,
      salesPrice: Money.parse('135.00'),
      costPrice: Money.parse('96.00'),
      stockPacks: 3,
      expiryDate: '2029-09-30',
      barcodes: const ['6224000437435'],
    ),
    Item(
      id: 2,
      itemCode: '123456',
      name: 'صنف بكوده',
      parts: 1,
      salesPrice: Money.parse('10.00'),
      costPrice: Money.parse('7.00'),
      stockPacks: 5,
      expiryDate: '2028-01-31',
    ),
    Item(
      id: 3,
      itemCode: '6224000437436',
      name: 'صنف بكود مش EAN',
      parts: 1,
      salesPrice: Money.parse('20.00'),
      costPrice: Money.parse('14.00'),
      stockPacks: 2,
      expiryDate: '2027-12-31',
      barcodes: const ['6224000437436'],
    ),
  ]);

  test('an EAN item is found by the barcode on the label', () async {
    final item = await itemForScan(store, '6224000437435');
    expect(item?.itemCode, '6224000437435');
  });

  test('his own numeric code is found as printed', () async {
    final item = await itemForScan(store, '123456');
    expect(item?.itemCode, '123456');
  });

  test('the leading zero of a padded code is dropped', () async {
    final item = await itemForScan(store, '06224000437436');
    expect(item?.itemCode, '6224000437436');
  });

  test('a code that belongs to nothing is nothing', () async {
    expect(await itemForScan(store, '999999'), isNull);
    expect(await itemForScan(store, '   '), isNull);
  });
}
