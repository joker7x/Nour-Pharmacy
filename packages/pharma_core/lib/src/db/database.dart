import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;

import '../money.dart';
import 'tables.dart';

part 'database.g.dart';

/// The on-device database. Same tables, column names and JSON shapes as the
/// Neon schema the desktop app writes to; the only deliberate difference is
/// that money is stored as integer piasters instead of floating point.
@DriftDatabase(tables: [
  Items,
  Vendors,
  PosTickets,
  PurchaseInvoices,
  Shifts,
  StockMovements,
  Expenses,
  SyncOutbox,
  SyncMeta,
  Customers,
  ShortageNotes,
  Settings,
])
class PharmacyDatabase extends _$PharmacyDatabase {
  PharmacyDatabase(super.e);

  /// Opens the database on disk. Never opens a network database: the app
  /// works offline and pushes through the outbox.
  factory PharmacyDatabase.open(String directory) {
    final file = File(p.join(directory, 'pharmacy.sqlite'));
    return PharmacyDatabase(NativeDatabase.createInBackground(file));
  }

  /// In-memory database, for tests and the demo mode.
  factory PharmacyDatabase.memory() =>
      PharmacyDatabase(NativeDatabase.memory());

  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) await m.createTable(expenses);
          if (from < 4) await m.createTable(customers);
          if (from < 5) await m.createTable(shortageNotes);
          if (from < 6) {
            await m.addColumn(items, items.hidden);
            await m.createTable(settings);
          }
          if (from < 7) {
            await m.addColumn(items, items.barcode);
            await m.addColumn(items, items.englishName);
            await m.addColumn(items, items.company);
            await m.addColumn(items, items.matchState);
          }
          if (from < 8) {
            await m.addColumn(items, items.barcodes);
            await m.addColumn(items, items.nameAr);
          }
          if (from < 3) {
            await m.addColumn(shifts, shifts.date);
            await m.addColumn(shifts, shifts.totalReturns);
            await m.addColumn(shifts, shifts.totalExpenses);
            await m.addColumn(shifts, shifts.expectedCash);
            await m.addColumn(shifts, shifts.actualCash);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await customStatement('PRAGMA journal_mode = WAL');
        },
      );
}
