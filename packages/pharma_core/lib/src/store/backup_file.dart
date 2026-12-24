import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

/// What a file he picked actually is, read before anything is replaced.
///
/// A restore is the one operation that can destroy the shop, so the file is
/// opened first and asked what it holds: a pharmacy database with his tables,
/// a file that is damaged, or a file that has nothing to do with the books.
/// Nothing is copied over until this says yes.
enum BackupVerdict { ok, notPharmacy, damaged }

class BackupInspection {
  const BackupInspection({
    required this.verdict,
    this.reason,
    this.schemaVersion = 0,
    this.tickets = 0,
    this.purchases = 0,
    this.items = 0,
    this.sold = 0,
    this.lastInvoice,
  });

  final BackupVerdict verdict;

  /// Why it was refused, in the words the screen shows.
  final String? reason;
  final int schemaVersion;
  final int tickets;
  final int purchases;
  final int items;

  /// Piastres sold across the tickets in the file.
  final int sold;

  /// The last day a ticket was written, `yyyy-mm-dd`.
  final String? lastInvoice;

  bool get restorable => verdict == BackupVerdict.ok;
}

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
