import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Where a backup lands on the phone: a backups folder beside the database,
/// so it is one file he can find and copy off the device.
Future<String> backupPath(String name) async {
  final documents = await getApplicationDocumentsDirectory();
  return p.join(documents.path, 'backups', name);
}
