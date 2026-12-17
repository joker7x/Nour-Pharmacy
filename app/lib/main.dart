import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pharma_core/pharma_core.dart';

import 'app.dart';
import 'data/providers.dart';
import 'data/seed.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The browser has no sqlite file, so the web build runs on the seeded
  // in-memory store. It exists to look at the screens, not to keep records.
  if (kIsWeb) {
    final store = MemoryPharmacyStore(items: const [], vendors: const []);
    await seedIfEmpty(store);
    runApp(ProviderScope(
      overrides: [storeProvider.overrideWithValue(store)],
      child: const PharmacyApp(),
    ));
    return;
  }

  final directory = await getApplicationDocumentsDirectory();
  final database = PharmacyDatabase.open(directory.path);
  final store = DriftPharmacyStore(database);
  await seedIfEmpty(store);

  runApp(ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(database),
      storeProvider.overrideWithValue(store),
    ],
    child: const PharmacyApp(),
  ));
}
