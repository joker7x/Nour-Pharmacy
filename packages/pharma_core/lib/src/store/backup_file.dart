import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import 'backup_verdict.dart';

/// Opens the file and reads it without touching anything on the phone.
BackupInspection inspectBackup(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    return const BackupInspection(
        verdict: BackupVerdict.damaged, reason: 'الملف مش موجود');
  }
  Database? db;
  try {
    db = sqlite3.open(path, mode: OpenMode.readOnly);
    final tables = db
        .select("SELECT name FROM sqlite_master WHERE type = 'table'")
        .map((row) => row['name'] as String)
        .toSet();
    if (!tables.contains('pos_tickets') || !tables.contains('items')) {
      return const BackupInspection(
          verdict: BackupVerdict.notPharmacy,
          reason: 'الملف ده مش نسخة من دفاتر الصيدلية');
    }
    final version = db.select('PRAGMA user_version').first.values.first as int;
    int count(String table) =>
        db!.select('SELECT count(*) AS n FROM "$table"').first['n'] as int;
    final sold = db.select('SELECT sum(grand_total) AS s FROM pos_tickets')
            .first['s'] ??
        0;
    final last = db
        .select('SELECT max(date) AS d FROM pos_tickets')
        .first['d'] as String?;
    return BackupInspection(
      verdict: BackupVerdict.ok,
      schemaVersion: version,
      tickets: count('pos_tickets'),
      purchases: tables.contains('purchase_invoices')
          ? count('purchase_invoices')
          : 0,
      items: count('items'),
      sold: sold is int ? sold : (sold as num).round(),
      lastInvoice: last,
    );
  } on SqliteException catch (error) {
    return BackupInspection(
      verdict: BackupVerdict.damaged,
      reason: 'الملف تالف ومقدرتش أقراه (${error.extendedResultCode})',
    );
  } catch (error) {
    return BackupInspection(
        verdict: BackupVerdict.damaged, reason: 'الملف تالف ومقدرتش أقراه');
  } finally {
    db?.dispose();
  }
}
