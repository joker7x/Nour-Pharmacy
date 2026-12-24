import 'dart:io';

import 'package:flutter/services.dart' show ByteData, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pharma_core/native.dart';

import 'backup.dart';
import 'providers.dart';

/// The phone's storage: one sqlite file in the app's documents folder.
Future<List<Override>> openStore() async {
  final directory = await getApplicationDocumentsDirectory();
  await _placeShippedDatabase(directory.path);
  final database = PharmacyDatabase.open(directory.path);
  final store = DriftPharmacyStore(database);
  // Nothing is read before the counter opens. The demo shelf and his stock
  // list are cleared and loaded once, behind the first screen, by the boot's
  // own maintenance - a launch that waits on them is a launch he cannot sell
  // on.
  return [
    databaseProvider.overrideWithValue(database),
    storeProvider.overrideWithValue(store),
    backupProvider.overrideWithValue(() => takeBackup(store)),
  ];
}

/// The shop as it shipped: his shelf and his whole history, already imported,
/// as a database file built at build time. The first run unpacks it into place
/// - one file copy - instead of writing 49,250 tickets row by row.
///
/// It never touches a file that is already there: an update finds the database
/// he has been selling on and opens it, with every sale, purchase and item he
/// added since.
const String kShippedDatabase = 'assets/pharmacy-base.sqlite.gz';

Future<void> _placeShippedDatabase(String directory) async {
  final file = File(p.join(directory, 'pharmacy.sqlite'));
  if (file.existsSync()) return;
  ByteData data;
  try {
    data = await rootBundle.load(kShippedDatabase);
  } catch (_) {
    // A build shipped without the database: the import brings it in instead.
    return;
  }
  final bytes =
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  final unpacked = gzip.decode(bytes);
  // Written beside the real name and then renamed, so a run cut short leaves
  // no half a database where the shop should be.
  final staging = File('${file.path}.incoming');
  await staging.writeAsBytes(unpacked, flush: true);
  await staging.rename(file.path);
}
