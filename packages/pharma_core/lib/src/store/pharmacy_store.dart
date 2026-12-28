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
import 'invoice_summary.dart';

/// Everything a use case needs from storage.
///
/// The contract that matters: [insertTicketIfAbsent] and
/// [insertPurchaseIfAbsent] report whether they actually inserted, and
/// [recordStockMovements] ignores a movement it has already seen. A sale that
/// is submitted twice therefore lands once, however it is retried.
abstract class PharmacyStore {
  Future<Item?> itemById(int id);
  Future<Item?> itemByCode(String code);
  Future<List<Item>> searchItems(String query, {int limit = 20});
  Future<List<Item>> allItems();

  /// One page of the shelf, for the screen he lives in: 14,183 items decoded
  /// on every open is the freeze, and a page is what he can see.
  Future<List<Item>> itemsPage(
      {int offset = 0, int limit = 60, bool inStockOnly = false});

  Future<int> itemsPageCount({bool inStockOnly = false});

  /// How many items are on the shelf as المخزون opens it: not deleted, and
  /// with something in stock. One count instead of decoding the whole catalog.
  Future<int> itemsInStockCount();

  /// How many items are short: touched by an operation and under their own
  /// limit, the same rule the shortage screens use. Counted in SQL so the home
  /// screen does not load the catalog and the whole movement ledger to add it
  /// up.
  Future<int> shortageCount();

  /// How many items run out within [days]: in stock, and dated on or before
  /// that day. Counted in SQL for the same reason.
  Future<int> expiringCount({int days = 30});

  /// How many items are standing still: in stock, and not a line on any
  /// completed ticket in the last [days] days. Counted in SQL in one pass over
  /// the ticket lines, because the obvious "no ticket contains this item"
  /// subquery runs once per item and took 56 seconds on his database for the
  /// same answer.
  Future<int> deadStockCount({int days = 90});

  /// The last day each item was a line on a completed ticket, as `yyyy-mm-dd`,
  /// for every item that has ever sold. One pass over the ticket lines: the
  /// screens that ask "when did this last move" need the real day, and an item
  /// that sold two hundred days ago is not an item that never sold.
  Future<Map<int, String>> lastSaleDays();
  Future<void> upsertItem(Item item);

  /// Writes a whole shelf in one go: the shop's own list is 2,243 rows, and
  /// one transaction beats 2,243 of them.
  Future<void> insertItems(List<Item> items);

  /// Writes rows over the ones already saved under the same id, for a catalog
  /// that supersedes what is on the shelf.
  Future<void> replaceItems(List<Item> items);

  /// The shortages notebook, one page per day: every note written on a date
  /// in the range, oldest first.
  Future<List<ShortageNote>> shortageNotesBetween(String from, String to);
  Future<bool> insertShortageNoteIfAbsent(ShortageNote note);

  /// Writes over the note with the same id: the name, how many he is short of,
  /// and the line he wrote beside it. Nothing else about it changes.
  Future<void> saveShortageNote(ShortageNote note);

  /// Takes a line off the page. It is the notebook, not the ledger: a name
  /// written by mistake or an item that came back in stock has to be clearable.
  Future<void> deleteShortageNote(String id);

  /// The shop's own settings, kept beside the data so every screen reads the
  /// same name.
  Future<Map<String, String>> appSettings();
  Future<void> setAppSetting(String key, String value);

  /// Removes rows the demo seed wrote, named by their fixed ids and nothing
  /// else. Returns how many rows went.
  Future<int> removeSeedRows({
    List<int> itemIds = const [],
    List<int> vendorIds = const [],
    List<String> ticketIds = const [],
    List<String> invoiceIds = const [],
    List<String> movementIds = const [],
    List<int> customerIds = const [],
  });

  Future<List<Customer>> customers();
  Future<void> upsertCustomer(Customer customer);
  /// Takes the card out of the book. The tickets he made stay: they carry the
  /// name he sold to, and money already taken is never rewritten.
  Future<void> deleteCustomer(int id);
  Future<Customer?> customerById(int id);

  Future<Vendor?> vendorById(int id);
  Future<List<Vendor>> vendors();
  Future<void> upsertVendor(Vendor vendor);

  /// Writes a shelf of suppliers in one go, and reports how many were already
  /// there. Used by the history import, which must be safe to run twice.
  Future<int> insertVendors(List<Vendor> vendors, {Set<String>? known});

  /// Writes whole tickets in one go, ignoring the ones already stored, and
  /// reports how many were skipped.
  /// [known] is the set of ids already in the table, when the caller has it:
  /// the import reads it once instead of once per batch.
  Future<int> insertTickets(List<PosTicket> tickets, {Set<String>? known});

  /// Writes whole supplier invoices in one go, ignoring the ones already
  /// stored, and reports how many were skipped.
  Future<int> insertPurchases(List<PurchaseInvoice> purchases,
      {Set<String>? known});

  /// The counts and the two sums the import is checked against, read from the
  /// tables themselves.
  Future<ImportTotals> importTotals();

  /// Every id already in the table, once, for a bulk load.
  Future<Set<String>> knownTicketIds();
  Future<Set<String>> knownPurchaseIds();
  Future<Set<String>> knownVendorIds();

  /// One transaction around the whole load, so the file is written once.
  Future<T> inTransaction<T>(Future<T> Function() body);

  /// The lookup indexes off while a bulk load runs, back on after it: writing
  /// 49,250 rows with six indexes live is the slowest way to do it.
  Future<void> setBulkIndexes(bool on);

  Future<int> nextTicketNumber(String date);
  Future<bool> insertTicketIfAbsent(PosTicket ticket);
  /// Writes a ticket over the one already saved under the same id. Used when
  /// he corrects a ticket, returns it, or voids it: the number and the row
  /// stay, the state changes.
  Future<void> saveTicket(PosTicket ticket);
  Future<PosTicket?> ticketById(String id);
  Future<List<PosTicket>> ticketsForDate(String date);

  /// Every ticket dated from [fromDate] to [toDate] inclusive, both as
  /// `yyyy-MM-dd`, newest first. The screens that look back over weeks or
  /// months read this instead of walking day by day.
  Future<List<PosTicket>> ticketsBetween(String fromDate, String toDate);
  Future<int> ticketCount({String? date});

  /// The returns written against one ticket. A line that already came back
  /// cannot come back a second time.
  Future<List<PosTicket>> returnsForTicket(String ticketId);

  /// One page of tickets, filtered and searched where the rows live.
  ///
  /// [from] and [to] are `yyyy-MM-dd` and empty means "no limit" — the archive
  /// opens with both empty and must show everything, not nothing. [query] is
  /// matched against the ticket number, the customer's name and the item names
  /// on the ticket. [status] of null keeps every state.
  Future<List<PosTicket>> ticketsMatching({
    String from = '',
    String to = '',
    String query = '',
    String? status,
    String? type,
    int limit = 200,
    int offset = 0,
  });

  /// How many tickets the same filter covers, and what they come to.
  Future<InvoiceSummary> ticketsSummary({
    String from = '',
    String to = '',
    String query = '',
    String? status,
  });

  /// Every ticket the item was sold on, newest first.
  Future<List<PosTicket>> ticketsWithItem(int itemId);

  Future<bool> insertPurchaseIfAbsent(PurchaseInvoice invoice);
  /// Writes a supplier invoice over the one already saved under the same id.
  Future<void> savePurchase(PurchaseInvoice invoice);
  Future<PurchaseInvoice?> purchaseById(String id);
  Future<int> purchaseCount();

  /// Supplier invoices dated from [fromDate] to [toDate] inclusive.
  /// Supplier id to what they took in the window, in piasters.
  Future<Map<int, int>> vendorTotals(String fromDate, String toDate);

  Future<List<PurchaseInvoice>> purchasesBetween(String fromDate, String toDate);

  /// One page of supplier invoices, filtered and searched where the rows live:
  /// the invoice number, the supplier's name and the item names on it.
  Future<List<PurchaseInvoice>> purchasesMatching({
    String from = '',
    String to = '',
    String query = '',
    String? status,
    int? vendorId,
    int? itemId,
    int limit = 200,
    int offset = 0,
  });

  Future<InvoiceSummary> purchasesSummary({
    String from = '',
    String to = '',
    String query = '',
    String? status,
    int? vendorId,
    int? itemId,
  });

  /// Every supplier invoice the item was bought on, newest first.
  Future<List<PurchaseInvoice>> purchasesWithItem(int itemId);

  /// Writes a whole, consistent copy of the database to [path], through the
  /// open connection, so a backup taken mid-write is never half a file.
  Future<void> copyDatabaseTo(String path);

  /// Cash taken out of the drawer between two `yyyy-MM-dd` dates.
  Future<List<Expense>> expensesBetween(String fromDate, String toDate);

  /// Records one payout from the drawer. Returns false when that id is already
  /// stored, so a retry can never double-count the money.
  Future<bool> insertExpenseIfAbsent(Expense expense);

  /// Shifts already closed, newest first.
  Future<List<Shift>> closedShifts({int limit = 30});

  /// Records a closed shift. Returns false when that id is already stored, so
  /// a retry cannot close the same shift twice.
  Future<bool> insertShiftIfAbsent(Shift shift);

  Future<void> recordStockMovements(List<StockMovement> movements);
  Future<void> applyStockDeltas(List<StockDelta> deltas);
  Future<int> stockMovementCount();
  Future<List<StockMovement>> movementsFor(String refType, String refId);

  /// The movements that touched one item, newest first. This is the ledger
  /// behind حركة الصنف on the item page.
  Future<List<StockMovement>> movementsForItem(int itemId, {int limit = 40});

  /// The items an operation has actually touched: a sale, a purchase invoice,
  /// an order to a supplier, a return, or a correction he made by hand. The
  /// opening balance a catalog load writes is not movement, so an item he has
  /// never touched is never here, however empty its shelf. نواقص is built from
  /// this set, which is why it starts empty and fills as he works.
  Future<Set<int>> movedItemIds();

  /// How many items are on this phone. A count, not a read: the launch asks
  /// this every time it starts, and the shelf is 14,000 rows.
  Future<int> itemCount();

  Future<void> enqueue(SyncOutboxEntry entry);
  Future<List<SyncOutboxEntry>> pendingOutbox();

  /// Rows in the queue whose name this build cannot read and whose record it
  /// cannot find on the phone. They stay where they are: he is the one who
  /// decides what to do with them, so the screen says how many there are
  /// instead of the number quietly shrinking.
  Future<int> unreadableOutboxCount();

  /// Takes a row out of the queue once the server has it. The queue is the
  /// only thing that knows what still needs to go up, so a row leaves it only
  /// when the server said yes.
  Future<void> clearOutboxEntry(int id);

  /// Counts a failed push without losing the row: the next drain tries again.
  Future<void> markOutboxAttempt(int id, String error);

  /// A small key/value corner for sync state: the catalogue version the phone
  /// has, the device id, the device token.
  Future<String?> syncValue(String key);
  Future<void> setSyncValue(String key, String value);
}
