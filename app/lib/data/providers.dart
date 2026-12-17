import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

/// Overridden in main() with the opened database and store.
final databaseProvider = Provider<PharmacyDatabase>((ref) {
  throw StateError('databaseProvider must be overridden in main()');
});

final storeProvider = Provider<PharmacyStore>((ref) {
  throw StateError('storeProvider must be overridden in main()');
});

final saveSaleProvider = Provider<SaveSale>((ref) {
  return SaveSale(store: ref.watch(storeProvider));
});

final savePurchaseProvider = Provider<SavePurchase>((ref) {
  return SavePurchase(store: ref.watch(storeProvider));
});

/// The shift the app is selling on. A real shift screen will set this; until
/// then the counter opens a shift at launch.
final shiftIdProvider = StateProvider<int>((ref) => 1);
