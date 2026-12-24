/// Native-only storage: the sqlite database and the drift store. Kept out of
/// the main library so the browser build never pulls in dart:io.
library;

export 'src/db/database.dart' hide StockMovement;
export 'src/store/backup_file.dart';
export 'src/store/drift_store.dart';
