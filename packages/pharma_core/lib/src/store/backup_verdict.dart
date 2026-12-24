/// What a file he picked actually is, read before anything is replaced.
///
/// Kept in the pure library so the browser build can name it: the reading
/// itself needs sqlite3 and lives in `backup_file.dart`, which is native only.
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
