import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';

import '../db/database.dart' hide StockMovement;
import '../models/customer.dart';
import '../models/expense.dart';
import '../models/import_totals.dart';
import '../models/item.dart';
import '../models/purchase.dart';
import '../models/sale.dart';
import '../models/shortage_note.dart';
import '../models/shift.dart';
import '../models/stock.dart';
import '../models/sync.dart';
import '../money.dart';
import 'invoice_summary.dart';
import 'pharmacy_store.dart';

/// The real store: SQLite through drift, on the same tables as the cloud
/// schema. Every write that touches stock happens inside one transaction with
/// the ticket it belongs to.
class DriftPharmacyStore implements PharmacyStore {
  DriftPharmacyStore(this.db);

  final PharmacyDatabase db;

  // ---------------------------------------------------------------- mapping

  Item _item(ItemRow row) => Item(
        id: row.id,
        itemCode: row.itemCode,
        name: row.name,
        commercialName: row.commercialName,
        activeSubstance: row.activeSubstance,
        barcodes: (row.barcodes ?? row.barcode ?? '')
            .split(';')
            .where((code) => code.isNotEmpty)
            .toList(),
        nameAr: row.nameAr,
        englishName: row.englishName,
        company: row.company,
        matchState: row.matchState,
        category: row.category,
        form: row.form,
        shelfLocation: row.shelfLocation,
        parts: row.parts,
        salesPrice: row.salesPrice,
        costPrice: row.costPrice,
        stockPacks: row.stockPacks,
        stockUnits: row.stockUnits,
        minStockAlert: row.minStockAlert,
        expiryDate: row.expiryDate ?? '',
        updatedAt: row.updatedAt ?? '',
        hidden: row.hidden,
        rev: row.rev,
      );

  ItemsCompanion _itemRow(Item item) => ItemsCompanion.insert(
        id: Value(item.id),
        itemCode: item.itemCode,
        name: item.name,
        commercialName: Value(item.commercialName),
        activeSubstance: Value(item.activeSubstance),
        barcode: Value(item.barcode),
        barcodes:
            Value(item.barcodes.isEmpty ? null : item.barcodes.join(';')),
        nameAr: Value(item.nameAr),
        englishName: Value(item.englishName),
        company: Value(item.company),
        matchState: Value(item.matchState),
        category: Value(item.category),
        form: Value(item.form),
        shelfLocation: Value(item.shelfLocation),
        parts: Value(item.parts),
        salesPrice: item.salesPrice,
        costPrice: item.costPrice,
        stockPacks: Value(item.stockPacks),
        stockUnits: Value(item.stockUnits),
        minStockAlert: Value(item.minStockAlert),
        expiryDate: Value(item.expiryDate.isEmpty ? null : item.expiryDate),
        updatedAt: Value(item.updatedAt.isEmpty ? null : item.updatedAt),
        hidden: Value(item.hidden),
        rev: Value(item.rev),
      );

  Vendor _vendor(VendorRow row) => Vendor(
        id: row.id,
        name: row.name,
        shortname: row.shortname,
        telephone: row.telephone,
        type: row.type,
        address: row.address,
        tradeDiscountBasisPoints: row.tradeDiscount,
        extraDiscountBasisPoints: row.extraDiscount,
        notes: row.notes,
        active: row.active,
        minimumOrder: row.minimumOrder,
        paymentTermsDays: row.paymentTermsDays,
      );

  VendorsCompanion _vendorRow(Vendor vendor) => VendorsCompanion.insert(
        id: Value(vendor.id),
        name: vendor.name,
        shortname: Value(vendor.shortname),
        telephone: Value(vendor.telephone),
        type: Value(vendor.type),
        address: Value(vendor.address),
        tradeDiscount: Value(vendor.tradeDiscountBasisPoints),
        extraDiscount: Value(vendor.extraDiscountBasisPoints),
        notes: Value(vendor.notes),
        active: Value(vendor.active),
        minimumOrder: Value(vendor.minimumOrder),
        paymentTermsDays: Value(vendor.paymentTermsDays),
      );

  // ------------------------------------------------------------------ items

  @override
  Future<Item?> itemById(int id) async {
    final row = await (db.select(db.items)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _item(row);
  }

  @override
  Future<Item?> itemByCode(String code) async {
    // A scan is either the item code or the barcode on the box; the shop's
    // list has both, and some rows have only one of them.
    final row = await (db.select(db.items)
          ..where((t) =>
              t.itemCode.equals(code) |
              t.barcode.equals(code) |
              t.barcodes.like('%$code%'))
          ..limit(4))
        .get();
    for (final candidate in row) {
      final item = _item(candidate);
      // An exact match only: the LIKE above is just the index into the rows.
      if (item.barcodes.contains(code)) return item;
    }
    return row.isEmpty ? null : _item(row.first);
  }

  @override
  Future<List<Item>> searchItems(String query, {int limit = 20}) async {
    final needle = '%${query.trim()}%';
    final rows = await (db.select(db.items)
          ..where((t) =>
              t.name.like(needle) |
              t.itemCode.like(needle) |
              t.barcodes.like(needle))
          ..orderBy([(t) => OrderingTerm(expression: t.name)])
          ..limit(limit))
        .get();
    return rows.map(_item).toList();
  }

  @override
  Future<int> itemsInStockCount() async {
    final row = await db.customSelect(
      'SELECT COUNT(*) AS n FROM items WHERE hidden = 0 '
      'AND (stock_packs != 0 OR stock_units != 0)',
    ).getSingle();
    return row.read<int>('n');
  }

  @override
  Future<int> shortageCount() async {
    final row = await db.customSelect(
      'SELECT COUNT(*) AS n FROM items i '
      'WHERE i.hidden = 0 '
      'AND (i.stock_packs * i.parts + i.stock_units) < (i.min_stock_alert * i.parts) '
      'AND EXISTS (SELECT 1 FROM stock_movements m '
      'WHERE m.item_id = i.id AND m.ref_type != \'open\')',
    ).getSingle();
    return row.read<int>('n');
  }

  @override
  Future<int> expiringCount({int days = 30}) async {
    final row = await db.customSelect(
      'SELECT COUNT(*) AS n FROM items WHERE hidden = 0 '
      "AND stock_packs > 0 AND expiry_date IS NOT NULL AND expiry_date != '' "
      'AND date(substr(expiry_date, 1, 10)) '
      "BETWEEN date('now') AND date('now', '+$days day')",
    ).getSingle();
    return row.read<int>('n');
  }

  @override
  Future<int> deadStockCount({int days = 90}) async {
    // One pass over the ticket lines, then a membership test per item. The
    // other shape - `NOT EXISTS (SELECT 1 FROM pos_tickets ...)` correlated on
    // the item - is the same question and took 55,787 ms against 32 ms here
    // for the same 1,318 on his database.
    final row = await db.customSelect(
      'SELECT COUNT(*) AS n FROM items i '
      'WHERE i.hidden = 0 AND i.stock_packs > 0 '
      'AND i.id NOT IN ('
      "  SELECT CAST(json_extract(j.value, '\$.itemId') AS INTEGER) "
      '  FROM pos_tickets t, json_each(t.lines) j '
      "  WHERE t.status = 'completed' "
      "  AND date(substr(t.date_iso, 1, 10)) >= date('now', '-$days day'))",
    ).getSingle();
    return row.read<int>('n');
  }

  @override
  Future<Map<int, String>> lastSaleDays() async {
    final rows = await db.customSelect(
      'SELECT CAST(json_extract(j.value, \'\$.itemId\') AS INTEGER) AS item, '
      'MAX(substr(t.date_iso, 1, 10)) AS day '
      'FROM pos_tickets t, json_each(t.lines) j '
      "WHERE t.status = 'completed' AND t.date_iso IS NOT NULL "
      'AND length(t.date_iso) >= 10 '
      'GROUP BY 1',
    ).get();
    final days = <int, String>{};
    for (final row in rows) {
      final id = row.read<int?>('item');
      final day = row.read<String?>('day');
      if (id == null || day == null || day.isEmpty) continue;
      days[id] = day;
    }
    return days;
  }

  @override
  Future<int> itemCount() async {
    final count = db.items.id.count();
    final row = await (db.selectOnly(db.items)..addColumns([count])).getSingle();
    return row.read(count) ?? 0;
  }

  @override
  Future<List<Item>> allItems() async =>
      (await db.select(db.items).get()).map(_item).toList();

  @override
  Future<List<Item>> itemsPage(
      {int offset = 0, int limit = 60, bool inStockOnly = false}) async {
    final query = db.select(db.items)
      ..where((t) => inStockOnly
          ? t.hidden.equals(false) &
              (t.stockPacks.isNotValue(0) | t.stockUnits.isNotValue(0))
          : t.hidden.equals(false))
      ..orderBy([(t) => OrderingTerm.asc(t.name)])
      ..limit(limit, offset: offset);
    final rows = await query.get();
    return [for (final row in rows) _item(row)];
  }

  @override
  Future<int> itemsPageCount({bool inStockOnly = false}) async {
    final row = await db.customSelect(
      'SELECT COUNT(*) AS n FROM items WHERE hidden = 0'
      '${inStockOnly ? ' AND (stock_packs != 0 OR stock_units != 0)' : ''}',
    ).getSingle();
    return row.read<int>('n');
  }

  @override
  Future<void> upsertItem(Item item) async {
    await db.into(db.items).insertOnConflictUpdate(_itemRow(item));
  }

  @override
  Future<void> insertItems(List<Item> items) async {
    if (items.isEmpty) return;
    await db.batch((batch) {
      batch.insertAll(db.items, items.map(_itemRow).toList(),
          mode: InsertMode.insertOrIgnore);
    });
  }

  @override
  Future<void> replaceItems(List<Item> items) async {
    if (items.isEmpty) return;
    await db.batch((batch) {
      batch.insertAll(db.items, items.map(_itemRow).toList(),
          mode: InsertMode.insertOrReplace);
    });
  }

  // -------------------------------------------------------------- customers

  @override
  Future<Map<String, String>> appSettings() async {
    final rows = await db.select(db.settings).get();
    return {for (final row in rows) row.key: row.value};
  }

  @override
  Future<void> setAppSetting(String key, String value) async {
    await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(key: key, value: value));
  }

  @override
  Future<int> removeSeedRows({
    List<int> itemIds = const [],
    List<int> vendorIds = const [],
    List<String> ticketIds = const [],
    List<String> invoiceIds = const [],
    List<String> movementIds = const [],
    List<int> customerIds = const [],
  }) async {
    var removed = 0;
    if (itemIds.isNotEmpty) {
      removed += await (db.delete(db.items)
            ..where((t) => t.id.isIn(itemIds)))
          .go();
    }
    if (vendorIds.isNotEmpty) {
      removed += await (db.delete(db.vendors)
            ..where((t) => t.id.isIn(vendorIds)))
          .go();
    }
    if (ticketIds.isNotEmpty) {
      removed += await (db.delete(db.posTickets)
            ..where((t) => t.id.isIn(ticketIds)))
          .go();
    }
    if (invoiceIds.isNotEmpty) {
      removed += await (db.delete(db.purchaseInvoices)
            ..where((t) => t.id.isIn(invoiceIds)))
          .go();
    }
    if (movementIds.isNotEmpty) {
      removed += await (db.delete(db.stockMovements)
            ..where((t) => t.id.isIn(movementIds)))
          .go();
    }
    if (customerIds.isNotEmpty) {
      removed += await (db.delete(db.customers)
            ..where((t) => t.id.isIn(customerIds)))
          .go();
    }
    return removed;
  }

  @override
  Future<List<Customer>> customers() async {
    final rows = await (db.select(db.customers)
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
    return rows.map(_customer).toList();
  }

  @override
  Future<void> upsertCustomer(Customer customer) async {
    await db.into(db.customers).insertOnConflictUpdate(CustomersCompanion.insert(
          id: Value(customer.id),
          name: customer.name,
          phone: Value(customer.phone),
          note: Value(customer.note),
          createdAt: Value(customer.createdAt),
          rev: Value(customer.rev),
        ));
  }

  @override
  Future<void> deleteCustomer(int id) async {
    await (db.delete(db.customers)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<Customer?> customerById(int id) async {
    final row = await (db.select(db.customers)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _customer(row);
  }

  Customer _customer(CustomerRow row) => Customer(
        id: row.id,
        name: row.name,
        phone: row.phone,
        note: row.note,
        createdAt: row.createdAt,
        rev: row.rev,
      );

  // ---------------------------------------------------------------- vendors

  @override
  Future<Vendor?> vendorById(int id) async {
    final row = await (db.select(db.vendors)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _vendor(row);
  }

  @override
  Future<List<Vendor>> vendors() async =>
      (await db.select(db.vendors).get()).map(_vendor).toList();

  @override
  Future<void> upsertVendor(Vendor vendor) async {
    await db.into(db.vendors).insertOnConflictUpdate(_vendorRow(vendor));
  }

  @override
  Future<int> insertVendors(List<Vendor> vendors, {Set<String>? known}) async {
    if (vendors.isEmpty) return 0;
    final ids = known ?? await knownVendorIds();
    final fresh = <Vendor>[];
    for (final vendor in vendors) {
      if (ids.add('${vendor.id}')) fresh.add(vendor);
    }
    await db.transaction(() async {
      await db.batch((batch) {
        for (final vendor in fresh) {
          batch.insert(db.vendors, _vendorRow(vendor),
              mode: InsertMode.insertOrIgnore);
        }
      });
    });
    return vendors.length - fresh.length;
  }

  @override
  Future<int> insertTickets(List<PosTicket> tickets,
      {Set<String>? known}) async {
    if (tickets.isEmpty) return 0;
    final ids = known ?? await knownTicketIds();
    final fresh = <PosTicket>[];
    for (final ticket in tickets) {
      if (ids.add(ticket.id)) fresh.add(ticket);
    }
    await db.transaction(() async {
      await db.batch((batch) {
        for (final ticket in fresh) {
          batch.insert(db.posTickets, _ticketRow(ticket),
              mode: InsertMode.insertOrIgnore);
        }
      });
    });
    return tickets.length - fresh.length;
  }

  @override
  Future<int> insertPurchases(List<PurchaseInvoice> purchases,
      {Set<String>? known}) async {
    if (purchases.isEmpty) return 0;
    final ids = known ?? await knownPurchaseIds();
    final fresh = <PurchaseInvoice>[];
    for (final invoice in purchases) {
      if (ids.add(invoice.id)) fresh.add(invoice);
    }
    await db.transaction(() async {
      await db.batch((batch) {
        for (final invoice in fresh) {
          batch.insert(db.purchaseInvoices, _purchaseRow(invoice),
              mode: InsertMode.insertOrIgnore);
        }
      });
    });
    return purchases.length - fresh.length;
  }

  @override
  Future<ImportTotals> importTotals() async {
    final vendorCount = db.vendors.id.count();
    final vendorRow =
        await (db.selectOnly(db.vendors)..addColumns([vendorCount]))
            .getSingle();
    final ticketCount = db.posTickets.id.count();
    final ticketRow =
        await (db.selectOnly(db.posTickets)..addColumns([ticketCount]))
            .getSingle();
    final cashCount = db.posTickets.id.count();
    final sales = db.posTickets.grandTotal.sum();
    final salesRow = await (db.selectOnly(db.posTickets)
          ..addColumns([cashCount, sales])
          ..where(db.posTickets.type.equals('cash')))
        .getSingle();
    final purchaseCount = db.purchaseInvoices.id.count();
    final purchaseSum = db.purchaseInvoices.grandTotal.sum();
    final purchaseRow = await (db.selectOnly(db.purchaseInvoices)
          ..addColumns([purchaseCount, purchaseSum]))
        .getSingle();
    return ImportTotals(
      vendors: vendorRow.read(vendorCount) ?? 0,
      tickets: ticketRow.read(ticketCount) ?? 0,
      purchases: purchaseRow.read(purchaseCount) ?? 0,
      salesCashTotal: Money(salesRow.read(sales) ?? 0),
      purchaseTotal: Money(purchaseRow.read(purchaseSum) ?? 0),
    );
  }

  @override
  Future<Set<String>> knownTicketIds() async {
    final query = db.selectOnly(db.posTickets)
      ..addColumns([db.posTickets.id]);
    return {
      for (final row in await query.get()) row.read(db.posTickets.id)!
    };
  }

  @override
  Future<Set<String>> knownPurchaseIds() async {
    final query = db.selectOnly(db.purchaseInvoices)
      ..addColumns([db.purchaseInvoices.id]);
    return {
      for (final row in await query.get())
        row.read(db.purchaseInvoices.id)!
    };
  }

  @override
  Future<Set<String>> knownVendorIds() async {
    final query = db.selectOnly(db.vendors)..addColumns([db.vendors.id]);
    return {
      for (final row in await query.get()) '${row.read(db.vendors.id)!}'
    };
  }

  @override
  Future<T> inTransaction<T>(Future<T> Function() body) =>
      db.transaction(() => body());

  @override
  Future<void> setBulkIndexes(bool on) async {
    final name = RegExp(r'INDEX IF NOT EXISTS (\w+)');
    for (final sql in PharmacyDatabase.lookupIndexes) {
      if (on) {
        await db.customStatement(sql);
      } else {
        final match = name.firstMatch(sql);
        if (match == null) continue;
        await db.customStatement(
            'DROP INDEX IF EXISTS ${match.group(1)}');
      }
    }
  }

  // ---------------------------------------------------------------- tickets

  @override
  Future<int> nextTicketNumber(String date) async {
    // One run of numbers for the whole shop, not one per day: a receipt that
    // says 1 has to be the first invoice there ever was, not the first today.
    final row = await db.customSelect(
      'SELECT COALESCE(MAX(CAST(ticket_number AS INTEGER)), 0) + 1 AS n '
      'FROM pos_tickets',
      readsFrom: {db.posTickets},
    ).getSingle();
    return row.read<int>('n');
  }

  @override
  Future<bool> insertTicketIfAbsent(PosTicket ticket) {
    return db.transaction(() async {
      final existing = await (db.select(db.posTickets)
            ..where((t) => t.id.equals(ticket.id)))
          .getSingleOrNull();
      if (existing != null) return false;
      await db.into(db.posTickets).insert(_ticketRow(ticket));
      return true;
    });
  }

  /// The day as it is printed, dd/MM/yyyy, or as it sorts, yyyy-MM-dd.
  static String isoDay(String printed) {
    if (printed.length >= 10 && printed[2] == '/' && printed[5] == '/') {
      return '${printed.substring(6, 10)}-${printed.substring(3, 5)}-'
          '${printed.substring(0, 2)}';
    }
    return printed;
  }

  PosTicketsCompanion _ticketRow(PosTicket ticket) =>
      PosTicketsCompanion.insert(
        id: ticket.id,
        ticketNumber: Value(ticket.ticketNumber),
        date: Value(ticket.date),
        dateIso: Value(isoDay(ticket.date)),
        time: Value(ticket.time),
        type: Value(ticket.type),
        cashier: Value(ticket.cashierName),
        shiftId: Value(ticket.shiftId),
        customerName: Value(ticket.customerName),
        customerPhone: Value(ticket.customerPhone),
        originalTicketId: Value(ticket.originalTicketId),
        deliveryAddress: Value(ticket.deliveryAddress),
        deliveryFee: Value(ticket.deliveryFee),
        subtotal: Value(ticket.subtotal),
        discount: Value(ticket.discount),
        grandTotal: Value(ticket.grandTotal),
        paidAmount: Value(ticket.paidAmount),
        changeAmount: Value(ticket.changeAmount),
        paymentMethod: Value(ticket.paymentMethod),
        status: Value(ticket.status),
        lines:
            Value(jsonEncode(ticket.lines.map((line) => line.toJson()).toList())),
        createdAt: Value(ticket.createdAt),
        rev: Value(ticket.rev),
      );

  @override
  Future<void> saveTicket(PosTicket ticket) async {
    // The same row builder the insert uses: a return's own ticket id was
    // dropped here while the insert kept it, so a saved return named no
    // ticket and returnsForTicket could not find it.
    await db.into(db.posTickets).insertOnConflictUpdate(_ticketRow(ticket));
  }

  @override
  Future<PosTicket?> ticketById(String id) async {
    final row = await (db.select(db.posTickets)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return null;
    return _ticketOf(row);
  }

  /// One row of the ticket table, decoded. The lines live in the row itself, so
  /// a page of tickets is one query — asking the database for each ticket again
  /// by its id, which is what this used to do, turned 4,000 tickets into 4,000
  /// queries and a second of the first screen.
  PosTicket _ticketOf(TicketRow row) {
    final lines = (jsonDecode(row.lines) as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(_saleLine)
        .toList();
    return PosTicket(
      id: row.id,
      ticketNumber: row.ticketNumber ?? '',
      type: row.type,
      date: row.date ?? '',
      time: row.time ?? '',
      createdAt: row.createdAt ?? '',
      shiftId: row.shiftId ?? 0,
      cashierName: row.cashier ?? '',
      lines: lines,
      subtotal: row.subtotal,
      discount: row.discount,
      grandTotal: row.grandTotal,
      paidAmount: row.paidAmount,
      changeAmount: row.changeAmount,
      paymentMethod: row.paymentMethod,
      status: row.status,
      originalTicketId: row.originalTicketId,
      rev: row.rev,
    );
  }

  @override
  Future<List<PosTicket>> ticketsForDate(String date) async {
    final rows = await (db.select(db.posTickets)
          ..where((t) => t.dateIso.equals(isoDay(date)))
          ..orderBy([(t) => OrderingTerm.desc(t.time)]))
        .get();
    return [for (final row in rows) _ticketOf(row)];
  }

  @override
  Future<List<PosTicket>> ticketsBetween(
      String fromDate, String toDate) async {
    final rows = await (db.select(db.posTickets)
          ..where((t) =>
              t.dateIso.isBiggerOrEqualValue(isoDay(fromDate)) &
              t.dateIso.isSmallerOrEqualValue(isoDay(toDate)))
          ..orderBy([
            (t) => OrderingTerm.desc(t.date),
            (t) => OrderingTerm.desc(t.time),
          ]))
        .get();
    return [for (final row in rows) _ticketOf(row)];
  }

  SaleLine _saleLine(Map<String, dynamic> json) {
    Money money(Object? value) => Money(
        (num.parse(value.toString()) * 100).round());
    return SaleLine(
      id: json['id'] as String,
      itemId: json['itemId'] as int,
      name: json['name'] as String,
      itemCode: json['itemCode'] as String,
      parts: json['parts'] as int,
      packs: json['packs'] as int,
      units: json['units'] as int,
      salesPrice: money(json['salesPrice']),
      unitPrice: money(json['unitPrice']),
      discountBasisPoints: ((json['discountPercent'] as num) * 100).round(),
      subtotal: money(json['subtotal']),
      discount: money(json['discountAmount']),
      lineTotal: money(json['lineTotal']),
      expiryDate: json['expiryDate'] as String? ?? '',
      costPrice: money(json['costPrice']),
    );
  }

  @override
  Future<List<PosTicket>> returnsForTicket(String ticketId) async {
    final rows = await (db.select(db.posTickets)
          ..where((t) => t.originalTicketId.equals(ticketId)))
        .get();
    return [
      for (final row in rows)
        _ticketFromRow({
          'id': row.id,
          'ticket_number': row.ticketNumber,
          'type': row.type,
          'date': row.date,
          'time': row.time,
          'created_at': row.createdAt,
          'shift_id': row.shiftId,
          'cashier': row.cashier,
          'customer_name': row.customerName,
          'customer_phone': row.customerPhone,
          'original_ticket_id': row.originalTicketId,
          'delivery_address': row.deliveryAddress,
          'delivery_fee': row.deliveryFee,
          'lines': row.lines,
          'subtotal': row.subtotal,
          'discount': row.discount,
          'grand_total': row.grandTotal,
          'paid_amount': row.paidAmount,
          'change_amount': row.changeAmount,
          'payment_method': row.paymentMethod,
          'status': row.status,
          'rev': row.rev,
        })
    ];
  }

  @override
  Future<int> ticketCount({String? date}) async {
    final count = db.posTickets.id.count();
    final query = db.selectOnly(db.posTickets)..addColumns([count]);
    if (date != null) {
      query.where(db.posTickets.date.equals(date));
    }
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  // --------------------------------------------------------------- purchase

  @override
  Future<bool> insertPurchaseIfAbsent(PurchaseInvoice invoice) {
    return db.transaction(() async {
      final existing = await (db.select(db.purchaseInvoices)
            ..where((t) => t.id.equals(invoice.id)))
          .getSingleOrNull();
      if (existing != null) return false;
      await db.into(db.purchaseInvoices).insert(_purchaseRow(invoice));
      return true;
    });
  }

  PurchaseInvoicesCompanion _purchaseRow(PurchaseInvoice invoice) =>
      PurchaseInvoicesCompanion.insert(
        id: invoice.id,
        invoiceNumber: Value(invoice.invoiceCode),
        vendorId: Value(invoice.vendorId),
        vendorName: Value(invoice.vendorName),
        date: Value(invoice.invoiceDate),
        dateIso: Value(isoDay(invoice.invoiceDate)),
        time: Value(invoice.time),
        subtotal: Value(invoice.subtotal),
        taxAmount: Value(invoice.taxTotal),
        discountAmount: Value(invoice.discountTotal),
        grandTotal: Value(invoice.grandTotal),
        status: Value(invoice.status),
        lines: Value(
            jsonEncode(invoice.lines.map((line) => line.toJson()).toList())),
        notes: Value(invoice.notes),
        rev: Value(invoice.rev),
      );

  @override
  Future<void> savePurchase(PurchaseInvoice invoice) async {
    await db.into(db.purchaseInvoices).insertOnConflictUpdate(
          PurchaseInvoicesCompanion.insert(
            id: invoice.id,
            invoiceNumber: Value(invoice.invoiceCode),
            vendorId: Value(invoice.vendorId),
            vendorName: Value(invoice.vendorName),
            date: Value(invoice.invoiceDate),
            dateIso: Value(isoDay(invoice.invoiceDate)),
            time: Value(invoice.time),
            subtotal: Value(invoice.subtotal),
            taxAmount: Value(invoice.taxTotal),
            discountAmount: Value(invoice.discountTotal),
            grandTotal: Value(invoice.grandTotal),
            status: Value(invoice.status),
            lines: Value(jsonEncode(
                invoice.lines.map((line) => line.toJson()).toList())),
            notes: Value(invoice.notes),
            rev: Value(invoice.rev),
          ),
        );
  }

  @override
  Future<PurchaseInvoice?> purchaseById(String id) async {
    final row = await (db.select(db.purchaseInvoices)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return null;
    return _purchaseOf(row);
  }

  /// One invoice row, decoded. Its lines are in the row, so a range of
  /// invoices is one query: asking for each invoice again by its id turned
  /// 1,719 supplier invoices into 1,719 queries.
  PurchaseInvoice _purchaseOf(PurchaseRow row) {
    final lines = (jsonDecode(row.lines) as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(_purchaseLine)
        .toList();
    return PurchaseInvoice(
      id: row.id,
      invoiceCode: row.invoiceNumber ?? '',
      vendorId: row.vendorId ?? 0,
      vendorName: row.vendorName ?? '',
      invoiceDate: row.date ?? '',
      time: row.time ?? '',
      lines: lines,
      subtotal: row.subtotal,
      taxTotal: row.taxAmount,
      discountTotal: row.discountAmount,
      grandTotal: row.grandTotal,
      status: row.status,
      notes: row.notes,
      rev: row.rev,
    );
  }

  PurchaseLine _purchaseLine(Map<String, dynamic> json) {
    Money money(Object? value) => Money(
        (num.parse(value.toString()) * 100).round());
    final packs = json['packs'] as int;
    final cost = money(json['costPrice']);
    final discount = LineDiscount.fromJson(json['discount']);
    final boxGross = cost.times(packs);
    final lineTotal = money(json['lineTotal']);
    final gross = json['gross'] != null
        ? money(json['gross'])
        : lineTotal +
            (discount?.deduction(
                    gross: lineTotal, boxGross: boxGross, packs: packs) ??
                Money.zero);
    final off = discount?.deduction(
            gross: gross, boxGross: boxGross, packs: packs) ??
        Money.zero;
    return PurchaseLine(
      id: json['id'] as String,
      itemId: json['itemId'] as int,
      name: json['name'] as String,
      itemCode: json['itemCode'] as String? ?? '',
      parts: json['parts'] as int? ?? 1,
      packs: packs,
      units: json['units'] as int,
      bonus: json['bonus'] as int,
      salesPrice: money(json['salesPrice']),
      costPrice: money(json['costPrice']),
      tradeDiscountBasisPoints: ((json['tradeDiscount'] as num) * 100).round(),
      extraDiscountBasisPoints: ((json['extraDiscount'] as num) * 100).round(),
      tax: money(json['tax']),
      lineTotal: lineTotal,
      expiryDate: json['expiryDate'] as String? ?? '',
      discount: discount,
      discountAmount: off,
      grossValue: gross,
    );
  }

  @override
  Future<int> purchaseCount() async {
    final count = db.purchaseInvoices.id.count();
    final row =
        await (db.selectOnly(db.purchaseInvoices)..addColumns([count])).getSingle();
    return row.read(count) ?? 0;
  }

  /// The WHERE clause the ticket archive shares between its page and its
  /// count, so the header and the list can never disagree.
  String _ticketWhere(String from, String to, String query, String? status,
      List<Variable<Object>> args,
      {String? type}) {
    final parts = <String>[];
    if (type != null) {
      parts.add('type = ?');
      args.add(Variable<String>(type));
    }
    if (from.isNotEmpty) {
      parts.add('date_iso >= ?');
      args.add(Variable<String>(isoDay(from)));
    }
    if (to.isNotEmpty) {
      parts.add('date_iso <= ?');
      args.add(Variable<String>(isoDay(to)));
    }
    if (status != null) {
      parts.add('status = ?');
      args.add(Variable<String>(status));
    }
    final q = query.trim();
    if (q.isNotEmpty) {
      final like = '%$q%';
      final day = isoDayPattern(q);
      parts.add(day == null
          ? '(ticket_number LIKE ? OR customer_name LIKE ? '
              'OR cashier LIKE ? OR lines LIKE ? OR date LIKE ?)'
          : '(ticket_number LIKE ? OR customer_name LIKE ? '
              'OR cashier LIKE ? OR lines LIKE ? OR date LIKE ? '
              'OR date_iso LIKE ?)');
      args.addAll([
        Variable<String>(like),
        Variable<String>(like),
        Variable<String>(like),
        Variable<String>(like),
        Variable<String>(like),
        if (day != null) Variable<String>(day),
      ]);
    }
    return parts.isEmpty ? '' : 'WHERE ${parts.join(' AND ')}';
  }

  @override
  Future<List<PosTicket>> ticketsMatching({
    String from = '',
    String to = '',
    String query = '',
    String? status,
    String? type,
    int limit = 200,
    int offset = 0,
  }) async {
    final args = <Variable<Object>>[];
    final where = _ticketWhere(from, to, query, status, args, type: type);
    final rows = await db.customSelect(
      'SELECT * FROM pos_tickets $where '
      'ORDER BY date_iso DESC, time DESC, ticket_number DESC '
      'LIMIT ? OFFSET ?',
      variables: [...args, Variable<int>(limit), Variable<int>(offset)],
    ).get();
    return [for (final row in rows) _ticketFromRow(row.data)];
  }

  @override
  Future<InvoiceSummary> ticketsSummary({
    String from = '',
    String to = '',
    String query = '',
    String? status,
  }) async {
    final args = <Variable<Object>>[];
    final where = _ticketWhere(from, to, query, status, args);
    final row = await db.customSelect(
      'SELECT COUNT(*) AS n, COALESCE(SUM(grand_total), 0) AS total '
      'FROM pos_tickets $where',
      variables: args,
    ).getSingle();
    return InvoiceSummary(
      row.read<int>('n'),
      Money(row.read<int>('total')),
    );
  }

  @override
  Future<List<PosTicket>> ticketsWithItem(int itemId) async {
    final rows = await db.customSelect(
      'SELECT * FROM pos_tickets WHERE lines LIKE ? '
      'ORDER BY date_iso DESC, time DESC',
      variables: [Variable<String>('%"itemId":$itemId,%')],
    ).get();
    return [
      for (final row in rows)
        if (_ticketFromRow(row.data).lines.any((l) => l.itemId == itemId))
          _ticketFromRow(row.data)
    ];
  }

  PosTicket _ticketFromRow(Map<String, Object?> row) {
    final lines = (jsonDecode(row['lines'] as String? ?? '[]') as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(_saleLine)
        .toList();
    // Row data from a plain select carries the converter's Money already,
    // while a hand-built map carries the stored piasters. Both come through
    // here, so it takes either.
    Money money(String column) {
      final value = row[column];
      if (value is Money) return value;
      return Money((value as int?) ?? 0);
    }
    return PosTicket(
      id: row['id'] as String,
      ticketNumber: row['ticket_number'] as String? ?? '',
      type: row['type'] as String? ?? 'cash',
      date: row['date'] as String? ?? '',
      time: row['time'] as String? ?? '',
      createdAt: row['created_at'] as String? ?? '',
      shiftId: row['shift_id'] as int? ?? 0,
      cashierName: row['cashier'] as String? ?? '',
      customerName: row['customer_name'] as String?,
      customerPhone: row['customer_phone'] as String?,
      originalTicketId: row['original_ticket_id'] as String?,
      deliveryAddress: row['delivery_address'] as String?,
      deliveryFee: money('delivery_fee'),
      lines: lines,
      subtotal: money('subtotal'),
      discount: money('discount'),
      grandTotal: money('grand_total'),
      paidAmount: money('paid_amount'),
      changeAmount: money('change_amount'),
      paymentMethod: row['payment_method'] as String? ?? 'cash',
      status: row['status'] as String? ?? 'completed',
      rev: row['rev'] as int? ?? 1,
    );
  }

  String _purchaseWhere(String from, String to, String query, String? status,
      int? vendorId, List<Variable<Object>> args, {int? itemId}) {
    final parts = <String>[];
    if (from.isNotEmpty) {
      parts.add('date_iso >= ?');
      args.add(Variable<String>(isoDay(from)));
    }
    if (to.isNotEmpty) {
      parts.add('date_iso <= ?');
      args.add(Variable<String>(isoDay(to)));
    }
    if (status != null) {
      parts.add('status = ?');
      args.add(Variable<String>(status));
    }
    if (vendorId != null) {
      parts.add('vendor_id = ?');
      args.add(Variable<int>(vendorId));
    }
    if (itemId != null) {
      parts.add('lines LIKE ?');
      args.add(Variable<String>('%"itemId":$itemId,%'));
    }
    final q = query.trim();
    if (q.isNotEmpty) {
      final like = '%$q%';
      final day = isoDayPattern(q);
      parts.add(day == null
          ? '(invoice_number LIKE ? OR vendor_name LIKE ? OR lines LIKE ? '
              'OR date LIKE ?)'
          : '(invoice_number LIKE ? OR vendor_name LIKE ? OR lines LIKE ? '
              'OR date LIKE ? OR date_iso LIKE ?)');
      args.addAll([
        Variable<String>(like),
        Variable<String>(like),
        Variable<String>(like),
        Variable<String>(like),
        if (day != null) Variable<String>(day),
      ]);
    }
    return parts.isEmpty ? '' : 'WHERE ${parts.join(' AND ')}';
  }

  @override
  Future<List<PurchaseInvoice>> purchasesMatching({
    String from = '',
    String to = '',
    String query = '',
    String? status,
    int? vendorId,
    int? itemId,
    int limit = 200,
    int offset = 0,
  }) async {
    final args = <Variable<Object>>[];
    final where =
        _purchaseWhere(from, to, query, status, vendorId, args, itemId: itemId);
    final rows = await db.customSelect(
      'SELECT * FROM purchase_invoices $where '
      'ORDER BY date_iso DESC, time DESC, invoice_number DESC '
      'LIMIT ? OFFSET ?',
      variables: [...args, Variable<int>(limit), Variable<int>(offset)],
    ).get();
    return [for (final row in rows) _purchaseFromRow(row.data)];
  }

  @override
  Future<InvoiceSummary> purchasesSummary({
    String from = '',
    String to = '',
    String query = '',
    String? status,
    int? vendorId,
    int? itemId,
  }) async {
    final args = <Variable<Object>>[];
    final where =
        _purchaseWhere(from, to, query, status, vendorId, args, itemId: itemId);
    final row = await db.customSelect(
      'SELECT COUNT(*) AS n, COALESCE(SUM(grand_total), 0) AS total '
      'FROM purchase_invoices $where',
      variables: args,
    ).getSingle();
    return InvoiceSummary(row.read<int>('n'), Money(row.read<int>('total')));
  }

  @override
  Future<List<PurchaseInvoice>> purchasesWithItem(int itemId) async {
    final rows = await db.customSelect(
      'SELECT * FROM purchase_invoices WHERE lines LIKE ? '
      'ORDER BY date_iso DESC, time DESC',
      variables: [Variable<String>('%"itemId":$itemId,%')],
    ).get();
    return [
      for (final row in rows)
        if (_purchaseFromRow(row.data).lines.any((l) => l.itemId == itemId))
          _purchaseFromRow(row.data)
    ];
  }

  PurchaseInvoice _purchaseFromRow(Map<String, Object?> row) {
    final lines = (jsonDecode(row['lines'] as String? ?? '[]') as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(_purchaseLine)
        .toList();
    Money money(String column) => Money((row[column] as int?) ?? 0);
    return PurchaseInvoice(
      id: row['id'] as String,
      invoiceCode: row['invoice_number'] as String? ?? '',
      vendorId: row['vendor_id'] as int? ?? 0,
      vendorName: row['vendor_name'] as String? ?? '',
      invoiceDate: row['date'] as String? ?? '',
      time: row['time'] as String? ?? '',
      lines: lines,
      subtotal: money('subtotal'),
      taxTotal: money('tax_amount'),
      discountTotal: money('discount_amount'),
      grandTotal: money('grand_total'),
      status: row['status'] as String? ?? 'received',
      notes: row['notes'] as String?,
      rev: row['rev'] as int? ?? 1,
    );
  }

  /// How much each supplier took in a window, in piasters. One GROUP BY, so
  /// the screens that order suppliers by "who do I actually buy from" do not
  /// have to walk 1,700 invoices in Dart to find out.
  @override
  Future<Map<int, int>> vendorTotals(String fromDate, String toDate) async {
    final rows = await db.customSelect(
      'SELECT vendor_id AS v, COALESCE(SUM(grand_total), 0) AS total '
      'FROM purchase_invoices '
      'WHERE date_iso >= ? AND date_iso <= ? AND vendor_id IS NOT NULL '
      'GROUP BY vendor_id',
      variables: [Variable.withString(isoDay(fromDate)),
                  Variable.withString(isoDay(toDate))],
    ).get();
    return {
      for (final row in rows)
        row.read<int>('v'): row.read<int>('total'),
    };
  }

  @override
  Future<List<PurchaseInvoice>> purchasesBetween(
      String fromDate, String toDate) async {
    final rows = await (db.select(db.purchaseInvoices)
          ..where((t) =>
              t.dateIso.isBiggerOrEqualValue(isoDay(fromDate)) &
              t.dateIso.isSmallerOrEqualValue(isoDay(toDate)))
          ..orderBy([(t) => OrderingTerm.desc(t.date)]))
        .get();
    return [for (final row in rows) _purchaseOf(row)];
  }

  @override
  Future<void> saveShortageNote(ShortageNote note) async {
    await (db.update(db.shortageNotes)..where((t) => t.id.equals(note.id))).write(
      ShortageNotesCompanion(
        name: Value(note.name),
        quantity: Value(note.quantity),
        note: Value(note.note),
        time: Value(note.time),
        rev: Value(note.rev),
      ),
    );
  }

  @override
  Future<void> deleteShortageNote(String id) async {
    await (db.delete(db.shortageNotes)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<List<ShortageNote>> shortageNotesBetween(
      String from, String to) async {
    final rows = await (db.select(db.shortageNotes)
          ..where((t) =>
              t.date.isBiggerOrEqualValue(from) &
              t.date.isSmallerOrEqualValue(to))
          ..orderBy([
            (t) => OrderingTerm.asc(t.date),
            (t) => OrderingTerm.asc(t.time),
          ]))
        .get();
    return rows
        .map((row) => ShortageNote(
              id: row.id,
              date: row.date,
              time: row.time,
              name: row.name,
              itemId: row.itemId,
              source: row.source,
              quantity: row.quantity,
              note: row.note,
              rev: row.rev,
            ))
        .toList();
  }

  @override
  Future<bool> insertShortageNoteIfAbsent(ShortageNote note) {
    return db.transaction(() async {
      final existing = await (db.select(db.shortageNotes)
            ..where((t) => t.id.equals(note.id)))
          .getSingleOrNull();
      if (existing != null) return false;
      await db.into(db.shortageNotes).insert(
            ShortageNotesCompanion.insert(
              id: note.id,
              date: note.date,
              time: Value(note.time),
              name: note.name,
              itemId: Value(note.itemId),
              source: Value(note.source),
              quantity: Value(note.quantity),
              note: Value(note.note),
              rev: Value(note.rev),
            ),
          );
      return true;
    });
  }

  // ------------------------------------------------------------------ stock

  @override
  Future<void> copyDatabaseTo(String path) async {
    final directory = path.substring(0, path.lastIndexOf('/'));
    await Directory(directory).create(recursive: true);
    // VACUUM INTO writes the whole database as one clean file while the app
    // keeps running; the quote is the only thing that needs escaping.
    final safe = path.replaceAll("'", "''");
    await db.customStatement("VACUUM INTO '$safe'");
  }

  @override
  Future<List<Expense>> expensesBetween(
      String fromDate, String toDate) async {
    final rows = await (db.select(db.expenses)
          ..where((e) =>
              e.date.isBiggerOrEqualValue(fromDate) &
              e.date.isSmallerOrEqualValue(toDate))
          ..orderBy([(e) => OrderingTerm.asc(e.time)]))
        .get();
    return rows
        .map((row) => Expense(
              id: row.id,
              date: row.date ?? '',
              time: row.time ?? '',
              kind: row.kind,
              amount: row.amount,
              note: row.note,
              rev: row.rev,
            ))
        .toList();
  }

  @override
  Future<bool> insertExpenseIfAbsent(Expense expense) async {
    final existing = await (db.select(db.expenses)
          ..where((e) => e.id.equals(expense.id)))
        .getSingleOrNull();
    if (existing != null) return false;
    await db.into(db.expenses).insert(ExpensesCompanion.insert(
          id: expense.id,
          date: Value(expense.date),
          time: Value(expense.time),
          kind: Value(expense.kind),
          amount: expense.amount,
          note: Value(expense.note),
          createdAt: Value(DateTime.now().toIso8601String()),
        ));
    return true;
  }

  @override
  Future<List<Shift>> closedShifts({int limit = 30}) async {
    final rows = await (db.select(db.shifts)
          ..orderBy([(t) => OrderingTerm.desc(t.startTime)])
          ..limit(limit))
        .get();
    return rows
        .map((row) => Shift(
              id: row.id,
              number: row.shiftNumber,
              date: row.date ?? '',
              openedAt: row.startTime ?? '',
              closedAt: row.endTime ?? '',
              cashierName: row.cashierName ?? '',
              sales: row.totalSales,
              returns: row.totalReturns,
              expenses: row.totalExpenses,
              expected: row.expectedCash,
              counted: row.actualCash ?? Money.zero,
              opening: row.openingBalance,
            ))
        .toList();
  }

  @override
  Future<bool> insertShiftIfAbsent(Shift shift) async {
    final existing = await (db.select(db.shifts)
          ..where((t) => t.id.equals(shift.id)))
        .getSingleOrNull();
    if (existing != null) return false;
    await db.into(db.shifts).insert(ShiftsCompanion.insert(
          id: shift.id,
          shiftNumber: shift.number,
          cashierName: Value(shift.cashierName),
          startTime: Value(shift.openedAt),
          endTime: Value(shift.closedAt),
          date: Value(shift.date),
          openingBalance: Value(shift.opening),
          closingBalance: Value(shift.counted),
          status: const Value('closed'),
          totalSales: Value(shift.sales),
          totalReturns: Value(shift.returns),
          totalExpenses: Value(shift.expenses),
          expectedCash: Value(shift.expected),
          actualCash: Value(shift.counted),
        ));
    return true;
  }

  @override
  Future<void> recordStockMovements(List<StockMovement> movements) async {
    if (movements.isEmpty) return;
    await db.batch((batch) {
      batch.insertAll(
        db.stockMovements,
        movements
            .map((m) => StockMovementsCompanion.insert(
                  id: m.id,
                  itemId: m.itemId,
                  refType: m.refType,
                  refId: m.refId,
                  packsDelta: Value(m.packsDelta),
                  unitsDelta: Value(m.unitsDelta),
                  at: m.at,
                  reason: Value(m.reason),
                ))
            .toList(),
        mode: InsertMode.insertOrIgnore,
      );
    });
  }

  @override
  Future<void> applyStockDeltas(List<StockDelta> deltas) {
    return db.transaction(() async {
      for (final delta in deltas) {
        final row = await (db.select(db.items)
              ..where((t) => t.id.equals(delta.itemId)))
            .getSingleOrNull();
        if (row == null) throw StateError('unknown item ${delta.itemId}');
        final item = _item(row);
        // Selling what is not on the shelf is allowed: he is at the counter
        // with a customer. The balance goes below zero to show what actually
        // left, and the item lands in نواقص.
        final strips =
            item.stripsOnHand + delta.packsDelta * item.parts + delta.unitsDelta;
        await (db.update(db.items)..where((t) => t.id.equals(delta.itemId))).write(
          ItemsCompanion(
            stockPacks: Value(strips ~/ item.parts),
            stockUnits: Value(strips % item.parts),
            salesPrice: delta.newSalesPrice == null
                ? const Value.absent()
                : Value(delta.newSalesPrice!),
            costPrice: delta.newCostPrice == null
                ? const Value.absent()
                : Value(delta.newCostPrice!),
            expiryDate: delta.newExpiryDate == null
                ? const Value.absent()
                : Value(delta.newExpiryDate),
          ),
        );
      }
    });
  }

  @override
  Future<int> stockMovementCount() async {
    final count = db.stockMovements.id.count();
    final row =
        await (db.selectOnly(db.stockMovements)..addColumns([count])).getSingle();
    return row.read(count) ?? 0;
  }

  @override
  Future<List<StockMovement>> movementsFor(String refType, String refId) async {
    final rows = await (db.select(db.stockMovements)
          ..where((t) => t.refType.equals(refType) & t.refId.equals(refId)))
        .get();
    return rows
        .map((row) => StockMovement(
              id: row.id,
              itemId: row.itemId,
              refType: row.refType,
              refId: row.refId,
              packsDelta: row.packsDelta,
              unitsDelta: row.unitsDelta,
              at: row.at,
              reason: row.reason,
            ))
        .toList();
  }

  // ------------------------------------------------------------------ sync

  @override
  Future<List<StockMovement>> movementsForItem(int itemId,
      {int limit = 40}) async {
    final rows = await (db.select(db.stockMovements)
          ..where((t) => t.itemId.equals(itemId))
          ..orderBy([(t) => OrderingTerm.desc(t.at)])
          ..limit(limit))
        .get();
    return rows
        .map((row) => StockMovement(
              id: row.id,
              itemId: row.itemId,
              refType: row.refType,
              refId: row.refId,
              packsDelta: row.packsDelta,
              unitsDelta: row.unitsDelta,
              at: row.at,
              reason: row.reason,
            ))
        .toList();
  }

  @override
  Future<Set<int>> movedItemIds() async {
    final query = db.selectOnly(db.stockMovements, distinct: true)
      ..addColumns([db.stockMovements.itemId])
      ..where(db.stockMovements.refType.equals('open').not());
    final rows = await query.get();
    return rows
        .map((row) => row.read(db.stockMovements.itemId))
        .whereType<int>()
        .toSet();
  }

  @override
  Future<void> enqueue(SyncOutboxEntry entry) async {
    await db.into(db.syncOutbox).insert(
          SyncOutboxCompanion.insert(
            entity: syncEntityWire(entry.entity),
            entityId: entry.entityId,
            action: syncActionWire(entry.action),
            payload: entry.payload,
            createdAt: entry.createdAt,
            attempts: Value(entry.attempts),
            lastError: Value(entry.lastError),
            rev: Value(entry.rev),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }
  @override
  Future<void> clearOutboxEntry(int id) async {
    await (db.delete(db.syncOutbox)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> markOutboxAttempt(int id, String error) async {
    final row = await (db.select(db.syncOutbox)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return;
    await (db.update(db.syncOutbox)..where((t) => t.id.equals(id))).write(
      SyncOutboxCompanion(
        attempts: Value(row.attempts + 1),
        lastError: Value(error.length > 400 ? error.substring(0, 400) : error),
      ),
    );
  }

  @override
  Future<String?> syncValue(String key) async {
    final row = await (db.select(db.syncMeta)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  @override
  Future<void> setSyncValue(String key, String value) async {
    await db.into(db.syncMeta).insertOnConflictUpdate(
          SyncMetaCompanion.insert(key: key, value: value),
        );
  }


  @override
  Future<int> unreadableOutboxCount() async {
    final rows = await db.select(db.syncOutbox).get();
    var count = 0;
    for (final row in rows) {
      if (syncEntityFromWire(row.entity) != null) continue;
      if (await _entityOfId(row.entityId) != null) continue;
      count++;
    }
    return count;
  }

  /// Which table an outbox row belongs to, asked of this phone's own data.
  Future<SyncEntity?> _entityOfId(String id) async {
    if (await ticketById(id) != null) return SyncEntity.ticket;
    if (await purchaseById(id) != null) return SyncEntity.purchase;
    if (await itemById(int.tryParse(id) ?? -1) != null) return SyncEntity.item;
    if (await vendorById(int.tryParse(id) ?? -1) != null) {
      return SyncEntity.vendor;
    }
    return null;
  }

  @override
  Future<List<SyncOutboxEntry>> pendingOutbox() async {
    final rows = await (db.select(db.syncOutbox)
          ..orderBy([(t) => OrderingTerm(expression: t.id)]))
        .get();
    final entries = <SyncOutboxEntry>[];
    for (final row in rows) {
      final action = syncActionFromWire(row.action) ?? SyncAction.upsert;
      // A row written by a build that named things differently (an obfuscated
      // release) carries a name this build cannot read. The record it points at
      // is still in this phone's own tables, so the queue is repaired from the
      // id rather than the row being thrown away: a sale he rang up must reach
      // the server.
      final entity = syncEntityFromWire(row.entity) ??
          await _entityOfId(row.entityId);
      if (entity == null) continue;
      entries.add(SyncOutboxEntry(
        id: row.id,
        entity: entity,
        entityId: row.entityId,
        action: action,
        payload: row.payload,
        createdAt: row.createdAt,
        attempts: row.attempts,
        lastError: row.lastError,
        rev: row.rev,
      ));
    }
    return entries;
  }
}
