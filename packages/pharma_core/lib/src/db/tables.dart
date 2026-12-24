import 'package:drift/drift.dart';

import '../money.dart';

/// Money in the database is always an integer number of piasters, mapped to
/// the `NUMERIC(12,2)` columns the desktop app writes on its way out.
class MoneyConverter extends TypeConverter<Money, int> {
  const MoneyConverter();

  @override
  Money fromSql(int fromDb) => Money(fromDb);

  @override
  int toSql(Money value) => value.piasters;
}

/// `items` — same columns as db/cloud/schema.sql.
@DataClassName('ItemRow')
class Items extends Table {
  IntColumn get id => integer()();
  TextColumn get itemCode => text().named('item_code')();
  TextColumn get name => text()();
  TextColumn get commercialName => text().named('commercial_name').nullable()();
  IntColumn get catalogId => integer().named('catalog_id').nullable()();
  IntColumn get parts => integer().withDefault(const Constant(1))();
  IntColumn get salesPrice =>
      integer().map(const MoneyConverter()).named('sales_price')();
  IntColumn get costPrice =>
      integer().map(const MoneyConverter()).named('cost_price')();
  IntColumn get stockPacks =>
      integer().named('stock_packs').withDefault(const Constant(0))();
  IntColumn get stockUnits =>
      integer().named('stock_units').withDefault(const Constant(0))();
  IntColumn get minStockAlert =>
      integer().named('min_stock_alert').withDefault(const Constant(10))();
  TextColumn get expiryDate => text().named('expiry_date').nullable()();
  TextColumn get shelfLocation => text().named('shelf_location').nullable()();
  TextColumn get activeSubstance =>
      text().named('active_substance').nullable()();

  /// The barcode on the box. Null when the item has none, which is a real
  /// state and not a missing value to be filled in.
  TextColumn get barcode => text().nullable()();

  /// Every barcode on the box, semicolon separated: the catalog carries up to
  /// eight for one item and every one of them has to scan to it.
  TextColumn get barcodes => text().nullable()();

  /// The Arabic name, when the catalog has one.
  TextColumn get nameAr => text().named('name_ar').nullable()();

  TextColumn get englishName => text().named('english_name').nullable()();
  TextColumn get company => text().nullable()();

  /// How the row was matched to the shop's own list, in the list's own words.
  TextColumn get matchState => text().named('match_state').nullable()();
  TextColumn get category => text().nullable()();
  TextColumn get form => text().nullable()();
  TextColumn get updatedAt => text().named('updated_at').nullable()();
  BoolColumn get hidden =>
      boolean().withDefault(const Constant(false))();

  IntColumn get rev => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};
}

/// `vendors` — the two money columns are local-only extras (the cloud table
/// has no minimum order or payment terms yet); they are never pushed.
@DataClassName('VendorRow')
class Vendors extends Table {
  IntColumn get id => integer()();
  TextColumn get name => text()();
  TextColumn get shortname => text().withDefault(const Constant(''))();
  TextColumn get telephone => text().withDefault(const Constant(''))();
  TextColumn get type => text().withDefault(const Constant('supplier'))();
  TextColumn get address => text().nullable()();
  IntColumn get tradeDiscount =>
      integer().named('trade_discount').withDefault(const Constant(0))();
  IntColumn get extraDiscount =>
      integer().named('extra_discount').withDefault(const Constant(0))();
  TextColumn get notes => text().nullable()();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
  IntColumn get minimumOrder => integer()
      .map(const MoneyConverter())
      .named('minimum_order')
      .withDefault(const Constant(0))();
  IntColumn get paymentTermsDays =>
      integer().named('payment_terms_days').withDefault(const Constant(0))();
  TextColumn get updatedAt => text().named('updated_at').nullable()();
  IntColumn get rev => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};
}

/// `pos_tickets` — `lines` stays a JSON document exactly as the desktop
/// writes it, so both apps read the same rows.
@DataClassName('TicketRow')
class PosTickets extends Table {
  TextColumn get id => text()();
  TextColumn get ticketNumber => text().named('ticket_number').nullable()();

  /// The day as it is printed, dd/MM/yyyy.
  TextColumn get date => text().nullable()();

  /// The same day as yyyy-MM-dd, so a range of days is a range of strings and
  /// not a walk through every row.
  TextColumn get dateIso => text().named('date_iso').nullable()();
  TextColumn get time => text().nullable()();
  TextColumn get type => text().withDefault(const Constant('cash'))();
  TextColumn get cashier => text().nullable()();
  IntColumn get shiftId => integer().named('shift_id').nullable()();

  /// The ticket a return came from. Null on a sale, and null on a return
  /// written before this column existed - those are found by their movement.
  TextColumn get originalTicketId =>
      text().named('original_ticket_id').nullable()();
  TextColumn get customerName => text().named('customer_name').nullable()();
  TextColumn get customerPhone => text().named('customer_phone').nullable()();
  TextColumn get deliveryAddress =>
      text().named('delivery_address').nullable()();
  IntColumn get deliveryFee => integer()
      .map(const MoneyConverter())
      .named('delivery_fee')
      .withDefault(const Constant(0))();
  IntColumn get subtotal =>
      integer().map(const MoneyConverter()).withDefault(const Constant(0))();
  IntColumn get discount =>
      integer().map(const MoneyConverter()).withDefault(const Constant(0))();
  IntColumn get grandTotal => integer()
      .map(const MoneyConverter())
      .named('grand_total')
      .withDefault(const Constant(0))();
  IntColumn get paidAmount => integer()
      .map(const MoneyConverter())
      .named('paid_amount')
      .withDefault(const Constant(0))();
  IntColumn get changeAmount => integer()
      .map(const MoneyConverter())
      .named('change_amount')
      .withDefault(const Constant(0))();
  TextColumn get paymentMethod =>
      text().named('payment_method').withDefault(const Constant('cash'))();
  TextColumn get status => text().withDefault(const Constant('completed'))();
  TextColumn get lines => text().withDefault(const Constant('[]'))();
  TextColumn get createdAt => text().named('created_at').nullable()();
  TextColumn get syncedAt => text().named('synced_at').nullable()();
  IntColumn get rev => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};
}

/// `purchase_invoices` — same shape as the cloud table.
@DataClassName('PurchaseRow')
class PurchaseInvoices extends Table {
  TextColumn get id => text()();
  TextColumn get invoiceNumber => text().named('invoice_number').nullable()();
  IntColumn get vendorId => integer().named('vendor_id').nullable()();
  TextColumn get vendorName => text().named('vendor_name').nullable()();
  TextColumn get vendorPhone => text().named('vendor_phone').nullable()();
  TextColumn get date => text().nullable()();
  TextColumn get dateIso => text().named('date_iso').nullable()();
  TextColumn get time => text().nullable()();
  IntColumn get subtotal =>
      integer().map(const MoneyConverter()).withDefault(const Constant(0))();
  IntColumn get taxAmount => integer()
      .map(const MoneyConverter())
      .named('tax_amount')
      .withDefault(const Constant(0))();
  IntColumn get discountAmount => integer()
      .map(const MoneyConverter())
      .named('discount_amount')
      .withDefault(const Constant(0))();
  IntColumn get grandTotal => integer()
      .map(const MoneyConverter())
      .named('grand_total')
      .withDefault(const Constant(0))();
  TextColumn get status => text().withDefault(const Constant('received'))();
  BoolColumn get isReturned =>
      boolean().named('is_returned').withDefault(const Constant(false))();
  TextColumn get lines => text().withDefault(const Constant('[]'))();
  TextColumn get notes => text().nullable()();
  TextColumn get createdAt => text().named('created_at').nullable()();
  TextColumn get syncedAt => text().named('synced_at').nullable()();
  IntColumn get rev => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};
}

/// `shifts` — the till session a sale belongs to.
@DataClassName('ShiftRow')
class Shifts extends Table {
  TextColumn get id => text()();
  IntColumn get shiftNumber => integer().named('shift_number')();
  TextColumn get cashierName => text().named('cashier_name').nullable()();
  TextColumn get startTime => text().named('start_time').nullable()();
  TextColumn get endTime => text().named('end_time').nullable()();
  IntColumn get openingBalance => integer()
      .map(const MoneyConverter())
      .named('opening_balance')
      .withDefault(const Constant(0))();
  IntColumn get closingBalance => integer()
      .map(const MoneyConverter())
      .named('closing_balance')
      .nullable()();
  IntColumn get totalSales => integer()
      .map(const MoneyConverter())
      .named('total_sales')
      .withDefault(const Constant(0))();
  TextColumn get status => text().withDefault(const Constant('open'))();
  TextColumn get date => text().nullable()();
  IntColumn get totalReturns => integer()
      .map(const MoneyConverter())
      .named('total_returns')
      .withDefault(const Constant(0))();
  IntColumn get totalExpenses => integer()
      .map(const MoneyConverter())
      .named('total_expenses')
      .withDefault(const Constant(0))();
  IntColumn get expectedCash => integer()
      .map(const MoneyConverter())
      .named('expected_cash')
      .withDefault(const Constant(0))();
  IntColumn get actualCash => integer()
      .map(const MoneyConverter())
      .named('actual_cash')
      .nullable()();
  TextColumn get syncedAt => text().named('synced_at').nullable()();
  IntColumn get rev => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};
}

/// `stock_movements` — local-only append-only ledger. It is the truth about
/// stock; `items.stock_packs` is a cache of it. The unique key is what makes a
/// replayed sale a no-op.
@DataClassName('StockMovementRow')
/// Cash taken out of the drawer during the day. The only spending the counter
/// records by hand; everything else is a supplier invoice.
class Expenses extends Table {
  TextColumn get id => text()();
  TextColumn get date => text().nullable()();
  TextColumn get time => text().nullable()();
  TextColumn get kind => text().withDefault(const Constant('general'))();
  IntColumn get amount => integer().map(const MoneyConverter())();
  TextColumn get note => text().nullable()();
  TextColumn get createdAt => text().named('created_at').nullable()();
  TextColumn get syncedAt => text().named('synced_at').nullable()();
  IntColumn get rev => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};
}

class StockMovements extends Table {
  TextColumn get id => text()();
  IntColumn get itemId => integer().named('item_id')();
  TextColumn get refType => text().named('ref_type')();
  TextColumn get refId => text().named('ref_id')();
  IntColumn get packsDelta =>
      integer().named('packs_delta').withDefault(const Constant(0))();
  IntColumn get unitsDelta =>
      integer().named('units_delta').withDefault(const Constant(0))();
  TextColumn get at => text()();
  TextColumn get reason => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
        {refType, refId, itemId}
      ];
}

/// `sync_outbox` — the push queue, same entry shape as the desktop app.
@DataClassName('OutboxRow')
class SyncOutbox extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entity => text()();
  TextColumn get entityId => text().named('entity_id')();
  TextColumn get action => text()();
  TextColumn get payload => text()();
  TextColumn get createdAt => text().named('created_at')();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().named('last_error').nullable()();
  IntColumn get rev => integer().withDefault(const Constant(1))();

  @override
  List<Set<Column>> get uniqueKeys => [
        {entity, entityId}
      ];
}

/// `sync_meta` — last pulled revision per table, so a pull resumes where it
/// stopped instead of re-downloading the catalogue.
@DataClassName('SyncMetaRow')
class SyncMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}


/// `customers` — the people who buy here, saved once so a name can be picked
/// instead of retyped. No balances: the counter is cash only.
@DataClassName('CustomerRow')
class Customers extends Table {
  IntColumn get id => integer()();
  TextColumn get name => text()();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get note => text().nullable()();
  TextColumn get createdAt => text().named('created_at').withDefault(const Constant(''))();
  IntColumn get rev => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};
}

/// `shortage_notes` — the daily shortages notebook: one row per line, on the
/// page of the day it was written.
@DataClassName('ShortageNoteRow')
class ShortageNotes extends Table {
  TextColumn get id => text()();
  TextColumn get date => text()();
  TextColumn get time => text().withDefault(const Constant(''))();
  TextColumn get name => text()();
  IntColumn get itemId => integer().named('item_id').nullable()();
  TextColumn get source => text().withDefault(const Constant('manual'))();

  /// How many he is short of, and a line he wants to remember with it.
  IntColumn get quantity => integer().withDefault(const Constant(1))();
  TextColumn get note => text().nullable()();
  IntColumn get rev => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};
}

/// `app_settings` — what the shop tells the app about itself: its name, and
/// anything else that used to be typed into the code.
@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
