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
  int get schemaVersion => 12;

  /// The ways he looks for an invoice: by its day, by its supplier, and by its
  /// number. With 49,250 tickets and 1,718 supplier invoices in the table,
  /// none of them may be a scan.
  static const List<String> lookupIndexes = [
    'CREATE INDEX IF NOT EXISTS idx_tickets_date ON pos_tickets(date_iso)',
    'CREATE INDEX IF NOT EXISTS idx_tickets_number ON pos_tickets(ticket_number)',
    'CREATE INDEX IF NOT EXISTS idx_tickets_type ON pos_tickets(type)',
    'CREATE INDEX IF NOT EXISTS idx_purchases_date ON purchase_invoices(date_iso)',
    'CREATE INDEX IF NOT EXISTS idx_purchases_vendor ON purchase_invoices(vendor_id)',
    'CREATE INDEX IF NOT EXISTS idx_purchases_number ON purchase_invoices(invoice_number)',
    // The counters the first screen asks for. They are dropped with the rest
    // during an import and rebuilt after it, so 49,250 rows go in without
    // three indexes being rewritten under them.
    'CREATE INDEX IF NOT EXISTS idx_movements_item ON stock_movements (item_id, ref_type)',
    'CREATE INDEX IF NOT EXISTS idx_items_stock ON items (hidden, stock_packs, stock_units)',
    'CREATE INDEX IF NOT EXISTS idx_tickets_day ON pos_tickets (date_iso, status)',
  ];

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          for (final sql in lookupIndexes) {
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
          // The sortable day has to exist before the indexes that read it are
          // built: a phone on 0.5.3 comes from 8, so both steps run in one go.
          if (from < 10) {
            await m.addColumn(posTickets, posTickets.dateIso);
            await m.addColumn(purchaseInvoices, purchaseInvoices.dateIso);
            // The day was already there, printed dd/MM/yyyy on a ticket and
            // either dd/MM/yyyy or an ISO stamp on a supplier invoice: the
            // sortable copy is built from whichever one the row carries, once.
            for (final table in ['pos_tickets', 'purchase_invoices']) {
              await customStatement(
                  "UPDATE $table SET date_iso = CASE "
                  "WHEN length(date) = 10 AND substr(date, 3, 1) = '/' "
                  "THEN substr(date, 7, 4) || '-' || substr(date, 4, 2) || '-' || substr(date, 1, 2) "
                  "WHEN length(date) >= 10 AND substr(date, 5, 1) = '-' "
                  "THEN substr(date, 1, 10) "
                  "ELSE NULL END "
                  "WHERE date IS NOT NULL AND length(date) >= 10");
            }
          }
          // A return remembers the ticket it came from, so one line can never
          // be paid back twice. Old returns keep a null here and are found by
          // the movement that carried them.
          if (from < 12) {
            await m.addColumn(posTickets, posTickets.originalTicketId);
          }
          // The notebook learned how many he is short of and a note beside it.
          if (from < 11) {
            await m.addColumn(shortageNotes, shortageNotes.quantity);
            await m.addColumn(shortageNotes, shortageNotes.note);
          }
          if (from < 9) {
            for (final sql in lookupIndexes) {
              await customStatement(sql);
            }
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
          for (final sql in lookupIndexes) {
            await customStatement(sql);
          }
        },
      );
}
