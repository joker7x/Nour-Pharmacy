import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import 'backup_path_io.dart' if (dart.library.js_interop) 'backup_path_web.dart'
    as paths;

/// A copy of his books, written beside the database with the day in its name.
/// The provider is the seam: on the phone it writes a real file, in the browser
/// there is nothing to copy and it says so.
final backupProvider = Provider<Future<String?> Function()>((ref) {
  throw StateError('backupProvider must be overridden in main()');
});

/// The file name of one backup: the day and the minute it was taken.
String backupName(DateTime at) {
  String two(int v) => v.toString().padLeft(2, '0');
  return 'nour-backup-${at.year}-${two(at.month)}-${two(at.day)}'
      '-${two(at.hour)}${two(at.minute)}.db';
}

/// One backup, taken through the store so the copy is whole even while the app
/// is writing: SQLite's own `VACUUM INTO` does the work.
Future<String?> takeBackup(PharmacyStore store, {DateTime? at}) async {
  final path = await paths.backupPath(backupName(at ?? DateTime.now()));
  await store.copyDatabaseTo(path);
  return path;
}
