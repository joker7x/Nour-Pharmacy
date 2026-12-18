import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/seed.dart';
import 'package:pharmacy_app/data/stock_file.dart';

/// The shop's own list, as the app loads it. These are the numbers he was
/// given, and every one of them has to come out of the file unchanged.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the whole list loads, and the sections add up to it', () async {
    final items = await loadStockFile();
    expect(items.length, 2243);

    final sections = <String, int>{};
    for (final item in items) {
      sections[item.category!] = (sections[item.category!] ?? 0) + 1;
    }
    expect(sections['أدوية'], 2169);
    expect(sections['مستحضرات وعناية'], 63);
    expect(sections['مستلزمات وأجهزة'], 10);
    expect(sections['أغذية وألبان'], 1);
    expect(sections.values.fold<int>(0, (a, b) => a + b), 2243);
  });

  test('every row keeps the state the list gave it', () async {
    final items = await loadStockFile();
    final states = <String, int>{};
    for (final item in items) {
      states[item.matchState!] = (states[item.matchState!] ?? 0) + 1;
    }
    expect(states['باركود'], 1193);
    expect(states['اسم'], 318);
    expect(states['مش متطابق'], 411);
    expect(states['راجع الاسم'], 116);
    expect(states['راجع الجرعة'], 140);
    expect(states['راجع الباركود'], 44);
    expect(states['راجع عدد العلبة'], 21);
    expect(states.values.fold<int>(0, (a, b) => a + b), 2243);
  });

  test('nothing is invented where the file is empty', () async {
    final items = await loadStockFile();

    // No barcode is a state, not a gap to be filled with the item code.
    final noBarcode = items.where((item) => item.barcode == null).toList();
    expect(noBarcode.length, 255);
    for (final item in noBarcode) {
      expect(item.itemCode.isNotEmpty, isTrue);
      expect(item.barcode, isNull);
    }

    // No expiry means no expiry: no sentinel date, no 9999.
    final noExpiry = items.where((item) => item.expiryDate.isEmpty).toList();
    expect(noExpiry.length, 233);
    for (final item in items) {
      expect(item.expiryDate.contains('9999'), isFalse);
      expect(item.expiryDate.contains('1900'), isFalse);
    }

    // A price is the file's price, never a default. One row in his list has
    // no cost at all, and it stays that way rather than being filled in.
    expect(items.every((item) => item.salesPrice.piasters > 0), isTrue);
    final noCost = items.where((item) => item.costPrice.piasters == 0).toList();
    expect(noCost.length, 1);
    expect(noCost.single.itemCode, 'I23864');
  });

  test('one row comes through exactly as the file has it', () async {
    final items = await loadStockFile();
    final item = items.firstWhere((i) => i.itemCode == '6221068000335');
    expect(item.name, 'SPASMOPYRALGIN 30TAB');
    expect(item.barcode, '6221068000335');
    expect(item.category, 'أدوية');
    expect(item.matchState, 'مش متطابق');
    expect(item.salesPrice, Money.parse('63.00'));
    expect(item.costPrice, Money.parse('45.26'));
    expect(item.stockPacks, 14949);
    expect(item.expiryDate, '2026-12-28');
    // «30TAB» in the name is three strips of ten.
    expect(item.parts, 3);
    // Every imported row starts on a three-box reorder point.
    expect(item.minStockAlert, 3);
  });

  test('loading twice does not double the shelf', () async {
    final store = MemoryPharmacyStore(items: const [], vendors: const []);
    await loadStock(store);
    expect((await store.allItems()).length, 2243);
    await loadStock(store);
    expect((await store.allItems()).length, 2243);
  });
}
