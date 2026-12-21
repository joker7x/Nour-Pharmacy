import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pharma_core/native.dart';

import 'backup.dart';
import 'providers.dart';
import 'seed.dart';

/// The phone's storage: one sqlite file in the app's documents folder.
Future<List<Override>> openStore() async {
  final directory = await getApplicationDocumentsDirectory();
  final database = PharmacyDatabase.open(directory.path);
  final store = DriftPharmacyStore(database);
  // The phone never gets the demo shelf. A build that already wrote it once
  // has it cleared here, by the seed's own ids.
  await clearSeed(store);
  // Then his own stock list, once. It is the shop's shelf from here on.
  await loadStock(store);
  return [
    databaseProvider.overrideWithValue(database),
    storeProvider.overrideWithValue(store),
    backupProvider.overrideWithValue(() => takeBackup(store)),
  ];
}
