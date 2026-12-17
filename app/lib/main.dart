import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pharma_core/pharma_core.dart';

import 'app.dart';
import 'data/providers.dart';
import 'data/seed.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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
