import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/seed.dart';
import 'package:pharmacy_app/data/stock_file.dart';

/// The shop's own list, as the app loads it. These are the numbers he was
/// given, and every one of them has to come out of the file unchanged.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the whole catalog loads, and the sections add up to it', () async {
    final items = await loadStockFile();
    expect(items.length, 14183);

    final sections = <String, int>{};
    for (final item in items) {
      sections[item.category!] = (sections[item.category!] ?? 0) + 1;
    }
    expect(sections['أدوية'], 9711);
    expect(sections['مستحضرات وعناية'], 4187);
    expect(sections['مستلزمات وأجهزة'], 238);
    expect(sections['أغذية وألبان'], 47);
    expect(sections.values.fold<int>(0, (a, b) => a + b), 14183);
  });

  test('the one flag the catalog carries is kept, not smoothed over', () async {
    final items = await loadStockFile();
    final flagged = items.where((item) => item.matchState != null).toList();
    expect(flagged.length, 472);
    expect(flagged.every((item) => item.matchState == 'راجع عدد العلبة'), isTrue);
  });

  test('nothing is invented where the file is empty', () async {
    final items = await loadStockFile();

    // No barcode is a state, not a gap to be filled with the item code.
    final noBarcode = items.where((item) => item.barcodes.isEmpty).toList();
    expect(noBarcode.length, 6199);
    for (final item in noBarcode) {
      expect(item.itemCode.isNotEmpty, isTrue);
      expect(item.barcode, isNull);
    }

    // No expiry means no expiry: no sentinel date, no 9999.
    final noExpiry = items.where((item) => item.expiryDate.isEmpty).toList();
    expect(noExpiry.length, 11568);
    for (final item in items) {
      expect(item.expiryDate.contains('9999'), isFalse);
      expect(item.expiryDate.contains('1900'), isFalse);
    }

    // A cost of 0 is unknown, not free: it stays 0 and the app does not work
    // profit out from it.
    final noCost = items.where((item) => item.costPrice.piasters == 0).toList();
    expect(noCost.length, 8195);
  });

  test('the two rows he named come through as the file has them', () async {
    final items = await loadStockFile();
    final abimol = items.firstWhere((i) => i.name.contains('ABIMOL 500MG 20TAB'));
    expect(abimol.parts, 2);
    expect(abimol.stockPacks, 9);
    expect(abimol.stockUnits, 1);
    expect(abimol.parts * abimol.stockPacks + abimol.stockUnits, 19);

    final adwiflam = items.firstWhere((i) => i.name.contains('ADWIFLAM 75ML6AMP'));
    expect(adwiflam.parts, 6);
    expect(adwiflam.stockPacks, 8);
    expect(adwiflam.stockUnits, 5);
    expect(adwiflam.parts * adwiflam.stockPacks + adwiflam.stockUnits, 53);
  });

  test('every item keeps its whole barcode list', () async {
    final items = await loadStockFile();
    final total = items.fold<int>(0, (sum, item) => sum + item.barcodes.length);
    expect(total, 10648);
    expect(items.where((item) => item.barcodes.length == 2).length, 839);
    expect(items.where((item) => item.barcodes.length == 3).length, 206);
    // Nothing is added to a row that has no barcodes: 6,199 items stay with
    // an empty list rather than borrowing their code as one.
    expect(items.where((item) => item.barcodes.isEmpty).length, 6199);
  });

  test('loading twice does not double the shelf', () async {
    final store = MemoryPharmacyStore(items: const [], vendors: const []);
    await loadStock(store);
    expect((await store.allItems()).length, 14183);
    await loadStock(store);
    expect((await store.allItems()).length, 14183);
  });
}
