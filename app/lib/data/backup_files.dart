/// The two things that make the daily copy a backup instead of a comfort: a
/// way to take the file off the phone, and a way to put one back. In the
/// browser there is no file to take and nothing to put back, so the page says
/// so instead of pretending.
export 'backup_files_io.dart' if (dart.library.js_interop) 'backup_files_web.dart';
