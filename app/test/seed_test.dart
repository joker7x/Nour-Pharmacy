import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/seed.dart';

/// The demo data must tie: for every item the movements behind it add up to
/// the balance the screens show.
void main() {
  test('every seeded item opens at the balance it shows', () async {
    final store = MemoryPharmacyStore();
    await seedIfEmpty(store);

    final items = await store.allItems();
    expect(items, isNotEmpty);
    for (final item in items) {
      final movements = await store.movementsForItem(item.id);
      expect(movements, isNotEmpty, reason: 'no ledger for ${item.name}');
      final packs = movements.fold<int>(0, (sum, m) => sum + m.packsDelta);
      final units = movements.fold<int>(0, (sum, m) => sum + m.unitsDelta);
      expect(packs, item.stockPacks, reason: '${item.name} packs');
      expect(units, item.stockUnits, reason: '${item.name} units');
    }
  });
}
