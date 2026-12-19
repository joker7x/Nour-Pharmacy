import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/purchase/purchase_controller.dart';

/// The catalog's expiry is a hint and a fallback. A date he typed on a batch is
/// his, and nothing overwrites it.
Item item() => Item(
      id: 1,
      itemCode: '6221045000341',
      name: 'ABIMOL 500MG 20TAB',
      parts: 2,
      salesPrice: Money.parse('24.00'),
      costPrice: Money.parse('16.93'),
      stockPacks: 9,
      minStockAlert: 10,
      expiryDate: '2026-11-30',
    );

ProviderContainer open(MemoryPharmacyStore store) {
  final container = ProviderContainer(
    overrides: [storeProvider.overrideWithValue(store)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('a date he typed is the date that is saved', () async {
    final store = MemoryPharmacyStore(
      items: [item()],
      vendors: const [Vendor(id: 1, name: 'ابن سينا للتوزيع')],
    );
    final container = open(store);
    final controller = container.read(purchaseControllerProvider.notifier);
    controller.addItem(item());
    controller.setVendor(const Vendor(id: 1, name: 'ابن سينا للتوزيع'));
    // What the sheet writes when he types 01/2029 himself.
    controller.update(0, (line) => line.copyWith(expiryDate: '2029-01'));

    final saved = await controller.save();
    expect(saved, isNotNull);
    expect(saved!.lines.first.expiryDate, '2029-01');
    final after = await store.itemById(1);
    expect(after!.expiryDate, '2029-01-01',
        reason: 'his date, not the catalog 2026-11-30');
  });

  test('an untouched field leaves the catalog date governing', () async {
    final store = MemoryPharmacyStore(
      items: [item()],
      vendors: const [Vendor(id: 1, name: 'ابن سينا للتوزيع')],
    );
    final container = open(store);
    final controller = container.read(purchaseControllerProvider.notifier);
    controller.addItem(item());
    controller.setVendor(const Vendor(id: 1, name: 'ابن سينا للتوزيع'));

    final saved = await controller.save();
    expect(saved!.lines.first.expiryDate, '2026-11-30');
    final after = await store.itemById(1);
    expect(after!.expiryDate, '2026-11-30',
        reason: 'the catalog date keeps its own day');
  });
}
