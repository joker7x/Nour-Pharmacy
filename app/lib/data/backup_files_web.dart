import 'package:pharma_core/pharma_core.dart';

/// Nothing here does anything in a browser: there is no file to share and no
/// database file to replace. The settings rows are hidden on the web, and
/// these stand in so the page still compiles.
class BackupFiles {
  static Future<void> share(String path,
      {String? title, String mime = 'application/octet-stream'}) async {}

  static BackupInspection inspect(String path) => const BackupInspection(
        verdict: BackupVerdict.notPharmacy,
        reason: 'النسخ الاحتياطي بيشتغل على الموبايل',
      );

  static Future<String> keepCurrent(PharmacyStore store, DateTime at) async => '';

  static Future<void> replaceDatabase(String pickedPath) async {}

  static Future<void> putBack(String keptPath) async {}

  static Future<String> moveBrokenAside() async => '';

  static Future<DateTime?> latest() async => null;
}
