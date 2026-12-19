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
  int get schemaVersion => 10;

  /// The ways he looks for an invoice: by its day, by its supplier, and by its
  /// number. With 49,250 tickets and 1,718 supplier invoices in the table,
  /// none of them may be a scan.
  static const List<String> _indexes = [
    'CREATE INDEX IF NOT EXISTS idx_tickets_date ON pos_tickets(date_iso)',
    'CREATE INDEX IF NOT EXISTS idx_tickets_number ON pos_tickets(ticket_number)',
    'CREATE INDEX IF NOT EXISTS idx_tickets_type ON pos_tickets(type)',
    'CREATE INDEX IF NOT EXISTS idx_purchases_date ON purchase_invoices(date_iso)',
    'CREATE INDEX IF NOT EXISTS idx_purchases_vendor ON purchase_invoices(vendor_id)',
    'CREATE INDEX IF NOT EXISTS idx_purchases_number ON purchase_invoices(invoice_number)',
  ];

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          for (final sql in _indexes) {
            await customStatement(sql);
          }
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
          if (from < 9) {
            for (final sql in _indexes) {
              await customStatement(sql);
            }
          }
          if (from < 10) {
            await m.addColumn(posTickets, posTickets.dateIso);
            await m.addColumn(purchaseInvoices, purchaseInvoices.dateIso);
            // The day was already there, printed dd/MM/yyyy: the sortable copy
            // is built from it, once.
            await customStatement(
                "UPDATE pos_tickets SET date_iso = substr(date, 7, 4) || '-' || "
                "substr(date, 4, 2) || '-' || substr(date, 1, 2) "
                "WHERE date IS NOT NULL AND length(date) = 10");
            await customStatement(
                "UPDATE purchase_invoices SET date_iso = substr(date, 7, 4) || '-' || "
                "substr(date, 4, 2) || '-' || substr(date, 1, 2) "
                "WHERE date IS NOT NULL AND length(date) = 10");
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
