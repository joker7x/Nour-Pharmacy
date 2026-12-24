import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import 'backup.dart';
import 'providers.dart';
import 'demo_shop.dart';

/// The browser's storage: a synthetic shelf held in memory, so the test build
/// is a real clickable app.
///
/// It carries none of his data on purpose — not his catalog, not his invoices,
/// not his suppliers. This page sits on a public URL, and his pharmacy's books
/// are not public. Nothing survives a refresh, and the page says so.
Future<List<Override>> openStore() async {
  final store = MemoryPharmacyStore(items: const [], vendors: const []);
  // An invented shop, built here at runtime: 600 made-up medicines, a month of
  // tickets, suppliers and customers that do not exist. Nothing of his, and no
  // file of his, because there is no file.
  await seedDemoShop(store);
  return [
    storeProvider.overrideWithValue(store),
    // Nothing to copy in a browser: the settings row says so instead of
    // pretending a backup happened.
    backupProvider.overrideWithValue(() async => null),
  ];
}
