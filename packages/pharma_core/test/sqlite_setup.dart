import 'dart:ffi';

import 'package:sqlite3/open.dart';

/// This box ships libsqlite3.so.0 without the unversioned symlink the sqlite3
/// package looks for first. On a phone sqlite3_flutter_libs supplies the
/// library, so this override exists only for desktop tests.
void useSystemSqlite() {
  open.overrideFor(
      OperatingSystem.linux, () => DynamicLibrary.open('libsqlite3.so.0'));
}
