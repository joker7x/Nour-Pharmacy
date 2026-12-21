/// A browser has no folder to write into: the settings row reports that
/// instead of promising a backup.
Future<String> backupPath(String name) async =>
    throw UnsupportedError('no files on the web build');
