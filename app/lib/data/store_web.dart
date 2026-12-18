import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import 'providers.dart';
import 'seed.dart';

/// The browser's storage: the same seeded shelf held in memory, so the test
/// build is a real clickable app. Nothing survives a refresh, and the page says
/// so rather than pretending.
Future<List<Override>> openStore() async {
  final store = MemoryPharmacyStore(items: const [], vendors: const []);
  await seedIfEmpty(store);
  return [storeProvider.overrideWithValue(store)];
}
