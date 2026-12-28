import '../models/customer.dart';
import '../models/expense.dart';
import '../models/import_totals.dart';
import '../money.dart';
import '../models/item.dart';
import '../models/purchase.dart';
import '../models/sale.dart';
import '../models/shortage_note.dart';
import '../models/shift.dart';
import '../models/stock.dart';
import '../models/sync.dart';
import 'invoice_summary.dart';
import 'pharmacy_store.dart';

/// `dd/MM/yyyy` or `yyyy-MM-dd` as `yyyy-MM-dd`, the day every range is
/// compared on.
String _isoOf(String printed) {
  if (printed.length >= 10 && printed[2] == '/' && printed[5] == '/') {
    return '${printed.substring(6, 10)}-${printed.substring(3, 5)}-'
        '${printed.substring(0, 2)}';
  }
  return printed;
}

/// In-memory store with the same guarantees as the SQLite one, used by tests
/// and by the demo mode of the app.
class MemoryPharmacyStore implements PharmacyStore {
  MemoryPharmacyStore({
    List<Item> items = const [],
    List<Vendor> vendors = const [],
  }) {
    for (final item in items) {
      _items[item.id] = item;
    }
    for (final vendor in vendors) {
      _vendors[vendor.id] = vendor;
    }
  }

  final Map<int, Item> _items = {};
  final Map<int, Vendor> _vendors = {};
  final Map<int, Customer> _customers = {};
  final Map<String, ShortageNote> _shortageNotes = {};
  final Map<String, String> _settings = {};
  final Map<String, PosTicket> _tickets = {};
  final Map<String, PurchaseInvoice> _purchases = {};
  final Map<String, StockMovement> _movements = {};
  final Map<String, Expense> _expenses = {};
  final Map<String, Shift> _shifts = {};
  final List<SyncOutboxEntry> _outbox = [];
  final Map<String, int> _ticketSequences = {};
  int _outboxSequence = 0;

  @override
  Future<Item?> itemById(int id) async => _items[id];

  @override
  Future<Item?> itemByCode(String code) async {
    for (final item in _items.values) {
      if (item.itemCode == code || item.barcodes.contains(code)) return item;
    }
    return null;
  }

  @override
  Future<List<Item>> searchItems(String query, {int limit = 20}) async {
    final needle = query.trim().toLowerCase();
    final matches = _items.values
        .where((item) =>
            needle.isEmpty ||
            item.name.toLowerCase().contains(needle) ||
            item.itemCode.contains(needle) ||
            item.barcodes.any((code) => code.contains(needle)))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return matches.take(limit).toList();
  }

  @override
  Future<int> itemsInStockCount() async => _items.values
      .where((item) =>
          !item.hidden && (item.stockPacks != 0 || item.stockUnits != 0))
      .length;

  @override
  Future<int> shortageCount() async {
    final moved = await movedItemIds();
    return _items.values
        .where((item) => !item.hidden && moved.contains(item.id) && item.isBelowMin)
        .length;
  }

  @override
  Future<int> expiringCount({int days = 30}) async {
    final now = DateTime.now();
    final limit = now.add(Duration(days: days));
    return _items.values.where((item) {
      if (item.hidden || item.stockPacks <= 0) return false;
      final when = DateTime.tryParse(item.expiryDate);
      if (when == null) return false;
      return !when.isBefore(DateTime(now.year, now.month, now.day)) &&
          !when.isAfter(limit);
    }).length;
  }

  @override
  Future<int> deadStockCount({int days = 90}) async {
    final now = DateTime.now();
    final cutoff = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: days));
    final selling = <int>{};
    for (final ticket in _tickets.values) {
      if (ticket.status != 'completed') continue;
      final day = DateTime.tryParse(_isoOf(ticket.date));
      if (day == null || day.isBefore(cutoff)) continue;
      for (final line in ticket.lines) {
        selling.add(line.itemId);
      }
    }
    return _items.values
        .where((item) =>
            !item.hidden && item.stockPacks > 0 && !selling.contains(item.id))
        .length;
  }

  @override
  Future<Map<int, String>> lastSaleDays() async {
    final days = <int, String>{};
    for (final ticket in _tickets.values) {
      if (ticket.status != 'completed') continue;
      final day = _isoOf(ticket.date);
      if (day.isEmpty) continue;
      for (final line in ticket.lines) {
        final seen = days[line.itemId];
        if (seen == null || day.compareTo(seen) > 0) days[line.itemId] = day;
      }
    }
    return days;
  }

  @override
  Future<List<Item>> allItems() async => _items.values.toList();

  @override
  Future<List<Item>> itemsPage(
      {int offset = 0, int limit = 60, bool inStockOnly = false}) async {
    final rows = _items.values
        .where((item) => !item.hidden)
        .where((item) => !inStockOnly || item.stockPacks != 0 || item.stockUnits != 0)
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return rows.skip(offset).take(limit).toList();
  }

  @override
  Future<int> itemsPageCount({bool inStockOnly = false}) async => _items.values
      .where((item) => !item.hidden)
      .where((item) =>
          !inStockOnly || item.stockPacks != 0 || item.stockUnits != 0)
      .length;

  @override
  Future<void> upsertItem(Item item) async {
    _items[item.id] = item;
  }

  @override
  Future<void> insertItems(List<Item> items) async {
    for (final item in items) {
      _items.putIfAbsent(item.id, () => item);
    }
  }

  @override
  Future<void> replaceItems(List<Item> items) async {
    for (final item in items) {
      _items[item.id] = item;
    }
  }

  @override
  Future<void> saveShortageNote(ShortageNote note) async {
    _shortageNotes[note.id] = note;
  }

  @override
  Future<void> deleteShortageNote(String id) async {
    _shortageNotes.remove(id);
  }

  @override
  Future<List<ShortageNote>> shortageNotesBetween(
      String from, String to) async {
    final rows = _shortageNotes.values
        .where((note) =>
            note.date.compareTo(from) >= 0 && note.date.compareTo(to) <= 0)
        .toList()
      ..sort((a, b) => '${a.date} ${a.time}'.compareTo('${b.date} ${b.time}'));
    return rows;
  }

  @override
  Future<bool> insertShortageNoteIfAbsent(ShortageNote note) async {
    if (_shortageNotes.containsKey(note.id)) return false;
    _shortageNotes[note.id] = note;
    return true;
  }

  /// The same filter the SQLite store puts in one query, done over the maps a
  /// test holds: one rule, two stores, so a test of a screen proves the screen.
  Iterable<PosTicket> _ticketMatches(
      {String from = '',
      String to = '',
      String query = '',
      String? status,
      String? type}) {
    final q = query.trim();
    final start = from.isEmpty ? '' : _isoOf(from);
    final end = to.isEmpty ? '' : _isoOf(to);
    return _tickets.values.where((ticket) {
      final day = _isoOf(ticket.date);
      if (start.isNotEmpty && day.compareTo(start) < 0) return false;
      if (end.isNotEmpty && day.compareTo(end) > 0) return false;
      if (status != null && ticket.status != status) return false;
      if (type != null && ticket.type != type) return false;
      if (q.isEmpty) return true;
      if (ticket.ticketNumber.contains(q)) return true;
      if ((ticket.customerName ?? '').contains(q)) return true;
      if (ticket.cashierName.contains(q)) return true;
      if (ticket.date.contains(q)) return true;
      final dayPattern = isoDayPattern(q);
      if (dayPattern != null &&
          _isoOf(ticket.date).contains(dayPattern.replaceAll('%', ''))) {
        return true;
      }
      return ticket.lines.any(
          (line) => line.name.contains(q) || line.itemCode.contains(q));
    }).toList()
      ..sort((a, b) {
        final byDay = _isoOf(b.date).compareTo(_isoOf(a.date));
        if (byDay != 0) return byDay;
        final byTime = b.time.compareTo(a.time);
        if (byTime != 0) return byTime;
        return b.ticketNumber.compareTo(a.ticketNumber);
      });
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
    final all = _ticketMatches(
        from: from, to: to, query: query, status: status, type: type);
    return all.skip(offset).take(limit).toList();
  }

  @override
  Future<InvoiceSummary> ticketsSummary({
    String from = '',
    String to = '',
    String query = '',
    String? status,
  }) async {
    final all = _ticketMatches(from: from, to: to, query: query, status: status);
    return InvoiceSummary(
        all.length, all.fold(Money.zero, (sum, t) => sum + t.grandTotal));
  }

  @override
  Future<List<PosTicket>> ticketsWithItem(int itemId) async => [
        for (final ticket in _tickets.values)
          if (ticket.lines.any((line) => line.itemId == itemId)) ticket
      ]..sort((a, b) => b.ticketNumber.compareTo(a.ticketNumber));

  Iterable<PurchaseInvoice> _purchaseMatches({
    String from = '',
    String to = '',
    String query = '',
    String? status,
    int? vendorId,
    int? itemId,
  }) {
    final q = query.trim();
    final start = from.isEmpty ? '' : _isoOf(from);
    final end = to.isEmpty ? '' : _isoOf(to);
    return _purchases.values.where((invoice) {
      final day = _isoOf(invoice.invoiceDate);
      if (start.isNotEmpty && day.compareTo(start) < 0) return false;
      if (end.isNotEmpty && day.compareTo(end) > 0) return false;
      if (status != null && invoice.status != status) return false;
      if (vendorId != null && invoice.vendorId != vendorId) return false;
      if (itemId != null &&
          !invoice.lines.any((line) => line.itemId == itemId)) {
        return false;
      }
      if (q.isEmpty) return true;
      if (invoice.invoiceCode.contains(q)) return true;
      if (invoice.vendorName.contains(q)) return true;
      if (invoice.invoiceDate.contains(q)) return true;
      final dayPattern = isoDayPattern(q);
      if (dayPattern != null &&
          _isoOf(invoice.invoiceDate).contains(dayPattern.replaceAll('%', ''))) {
        return true;
      }
      return invoice.lines.any(
          (line) => line.name.contains(q) || line.itemCode.contains(q));
    }).toList()
      ..sort((a, b) {
        final byDay = _isoOf(b.invoiceDate).compareTo(_isoOf(a.invoiceDate));
        if (byDay != 0) return byDay;
        return b.invoiceCode.compareTo(a.invoiceCode);
      });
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
    final all = _purchaseMatches(
        from: from,
        to: to,
        query: query,
        status: status,
        vendorId: vendorId,
        itemId: itemId);
    return all.skip(offset).take(limit).toList();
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
    final all = _purchaseMatches(
        from: from,
        to: to,
        query: query,
        status: status,
        vendorId: vendorId,
        itemId: itemId);
    return InvoiceSummary(
        all.length, all.fold(Money.zero, (sum, i) => sum + i.grandTotal));
  }

  @override
  Future<List<PurchaseInvoice>> purchasesWithItem(int itemId) async => [
        for (final invoice in _purchases.values)
          if (invoice.lines.any((line) => line.itemId == itemId)) invoice
      ]..sort((a, b) => b.invoiceCode.compareTo(a.invoiceCode));

  @override
  Future<Map<String, String>> appSettings() async => {..._settings};

  @override
  Future<void> setAppSetting(String key, String value) async {
    _settings[key] = value;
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
    for (final id in itemIds) {
      if (_items.remove(id) != null) removed++;
    }
    for (final id in vendorIds) {
      if (_vendors.remove(id) != null) removed++;
    }
    for (final id in ticketIds) {
      if (_tickets.remove(id) != null) removed++;
    }
    for (final id in invoiceIds) {
      if (_purchases.remove(id) != null) removed++;
    }
    for (final id in movementIds) {
      if (_movements.remove(id) != null) removed++;
    }
    for (final id in customerIds) {
      if (_customers.remove(id) != null) removed++;
    }
    return removed;
  }

  @override
  Future<List<Customer>> customers() async => _customers.values.toList();

  @override
  Future<void> upsertCustomer(Customer customer) async {
    _customers[customer.id] = customer;
  }

  @override
  Future<void> deleteCustomer(int id) async => _customers.remove(id);

  @override
  Future<Customer?> customerById(int id) async => _customers[id];

  @override
  Future<Vendor?> vendorById(int id) async => _vendors[id];

  @override
  Future<List<Vendor>> vendors() async => _vendors.values.toList();

  @override
  Future<int> insertVendors(List<Vendor> vendors,
      {Set<String>? known}) async {
    var skipped = 0;
    for (final vendor in vendors) {
      if (_vendors.containsKey(vendor.id)) {
        skipped++;
        continue;
      }
      _vendors[vendor.id] = vendor;
    }
    return skipped;
  }

  @override
  Future<int> insertTickets(List<PosTicket> tickets,
      {Set<String>? known}) async {
    var skipped = 0;
    for (final ticket in tickets) {
      if (_tickets.containsKey(ticket.id)) {
        skipped++;
        continue;
      }
      _tickets[ticket.id] = ticket;
    }
    return skipped;
  }

  @override
  Future<int> insertPurchases(List<PurchaseInvoice> purchases,
      {Set<String>? known}) async {
    var skipped = 0;
    for (final invoice in purchases) {
      if (_purchases.containsKey(invoice.id)) {
        skipped++;
        continue;
      }
      _purchases[invoice.id] = invoice;
    }
    return skipped;
  }

  @override
  Future<Set<String>> knownTicketIds() async => _tickets.keys.toSet();

  @override
  Future<Set<String>> knownPurchaseIds() async => _purchases.keys.toSet();

  @override
  Future<Set<String>> knownVendorIds() async =>
      {for (final id in _vendors.keys) '$id'};

  @override
  Future<T> inTransaction<T>(Future<T> Function() body) => body();

  @override
  Future<void> setBulkIndexes(bool on) async {}

  @override
  Future<ImportTotals> importTotals() async {
    var sales = Money.zero;
    for (final ticket in _tickets.values) {
      if (ticket.type == 'cash') sales = sales + ticket.grandTotal;
    }
    var purchases = Money.zero;
    for (final invoice in _purchases.values) {
      purchases = purchases + invoice.grandTotal;
    }
    return ImportTotals(
      vendors: _vendors.length,
      tickets: _tickets.length,
      purchases: _purchases.length,
      salesCashTotal: sales,
      purchaseTotal: purchases,
    );
  }

  @override
  Future<Map<int, int>> vendorTotals(String fromDate, String toDate) async {
    final totals = <int, int>{};
    for (final invoice in _purchases.values) {
      final day = invoice.invoiceDate;
      if (day.compareTo(fromDate) < 0 || day.compareTo(toDate) > 0) continue;
      totals[invoice.vendorId] =
          (totals[invoice.vendorId] ?? 0) + invoice.grandTotal.piasters;
    }
    return totals;
  }

  @override
  Future<void> upsertVendor(Vendor vendor) async {
    _vendors[vendor.id] = vendor;
  }

  @override
  Future<int> nextTicketNumber(String date) async {
    // One run of numbers for the whole shop, exactly as the phone's own store
    // numbers them: a receipt that says 1 has to be the first invoice there
    // ever was, not the first today. The demo used to restart at 1 beside
    // tickets numbered 1331.
    var max = 0;
    for (final ticket in _tickets.values) {
      final n = int.tryParse(ticket.ticketNumber ?? '');
      if (n != null && n > max) max = n;
    }
    final next = max + 1;
    _ticketSequences[date] = next;
    return next;
  }

  @override
  Future<bool> insertTicketIfAbsent(PosTicket ticket) async {
    if (_tickets.containsKey(ticket.id)) return false;
    _tickets[ticket.id] = ticket;
    return true;
  }

  @override
  Future<void> saveTicket(PosTicket ticket) async {
    _tickets[ticket.id] = ticket;
  }

  @override
  Future<PosTicket?> ticketById(String id) async => _tickets[id];

  @override
  Future<List<PosTicket>> returnsForTicket(String ticketId) async => _tickets
      .values
      .where((ticket) => ticket.originalTicketId == ticketId)
      .toList();

  @override
  Future<List<PosTicket>> ticketsForDate(String date) async => _tickets.values
      .where((ticket) => _isoDay(ticket.date) == _isoDay(date))
      .toList()
    ..sort((a, b) => b.time.compareTo(a.time));

  /// dd/MM/yyyy or yyyy-MM-dd, whichever the caller or the row carries.
  static String _isoDay(String printed) {
    if (printed.length >= 10 && printed[2] == '/' && printed[5] == '/') {
      return '${printed.substring(6, 10)}-${printed.substring(3, 5)}-'
          '${printed.substring(0, 2)}';
    }
    return printed;
  }

  @override
  Future<List<PosTicket>> ticketsBetween(String fromDate, String toDate) async =>
      _tickets.values
          .where((ticket) =>
              _isoDay(ticket.date).compareTo(_isoDay(fromDate)) >= 0 &&
              _isoDay(ticket.date).compareTo(_isoDay(toDate)) <= 0)
          .toList()
        ..sort((a, b) => b.date == a.date
            ? b.time.compareTo(a.time)
            : _isoDay(b.date).compareTo(_isoDay(a.date)));

  @override
  Future<int> ticketCount({String? date}) async => date == null
      ? _tickets.length
      : _tickets.values.where((ticket) => ticket.date == date).length;

  @override
  Future<bool> insertPurchaseIfAbsent(PurchaseInvoice invoice) async {
    if (_purchases.containsKey(invoice.id)) return false;
    _purchases[invoice.id] = invoice;
    return true;
  }

  @override
  Future<void> savePurchase(PurchaseInvoice invoice) async {
    _purchases[invoice.id] = invoice;
  }

  @override
  Future<PurchaseInvoice?> purchaseById(String id) async => _purchases[id];

  @override
  Future<int> purchaseCount() async => _purchases.length;

  @override
  Future<List<PurchaseInvoice>> purchasesBetween(
          String fromDate, String toDate) async =>
      _purchases.values
          .where((invoice) =>
              _isoDay(invoice.invoiceDate).compareTo(_isoDay(fromDate)) >= 0 &&
              _isoDay(invoice.invoiceDate).compareTo(_isoDay(toDate)) <= 0)
          .toList()
        ..sort((a, b) =>
            _isoDay(b.invoiceDate).compareTo(_isoDay(a.invoiceDate)));

  @override
  Future<void> copyDatabaseTo(String path) async {
    // Nothing on disk to copy: the memory store is a test and a browser.
    throw UnsupportedError('the memory store has no file to copy');
  }

  @override
  Future<List<Expense>> expensesBetween(String fromDate, String toDate) async =>
      _expenses.values
          .where((expense) =>
              expense.date.compareTo(fromDate) >= 0 &&
              expense.date.compareTo(toDate) <= 0)
          .toList()
        ..sort((a, b) => (a.time).compareTo(b.time));

  @override
  Future<bool> insertExpenseIfAbsent(Expense expense) async {
    if (_expenses.containsKey(expense.id)) return false;
    _expenses[expense.id] = expense;
    return true;
  }

  @override
  Future<List<Shift>> closedShifts({int limit = 30}) async =>
      (_shifts.values.toList()
            ..sort((a, b) => b.closedAt.compareTo(a.closedAt)))
          .take(limit)
          .toList();

  @override
  Future<bool> insertShiftIfAbsent(Shift shift) async {
    if (_shifts.containsKey(shift.id)) return false;
    _shifts[shift.id] = shift;
    return true;
  }

  @override
  Future<void> recordStockMovements(List<StockMovement> movements) async {
    for (final movement in movements) {
      _movements.putIfAbsent(movement.key, () => movement);
    }
  }

  @override
  Future<void> applyStockDeltas(List<StockDelta> deltas) async {
    for (final delta in deltas) {
      final item = _items[delta.itemId];
      if (item == null) throw StateError('unknown item ${delta.itemId}');
      final strips = item.stripsOnHand +
          delta.packsDelta * item.parts +
          delta.unitsDelta;
      // A balance may go below zero: he sells what is not on the shelf.
      _items[delta.itemId] = item.copyWith(
        stockPacks: strips ~/ item.parts,
        stockUnits: strips % item.parts,
        salesPrice: delta.newSalesPrice,
        costPrice: delta.newCostPrice,
        expiryDate: delta.newExpiryDate,
      );
    }
  }

  @override
  Future<int> stockMovementCount() async => _movements.length;

  @override
  Future<List<StockMovement>> movementsFor(String refType, String refId) async =>
      _movements.values
          .where((m) => m.refType == refType && m.refId == refId)
          .toList();

  @override
  Future<List<StockMovement>> movementsForItem(int itemId,
      {int limit = 40}) async {
    final rows = _movements.values.where((m) => m.itemId == itemId).toList()
      ..sort((a, b) => b.at.compareTo(a.at));
    return rows.take(limit).toList();
  }

  @override
  Future<Set<int>> movedItemIds() async => _movements.values
      .where((m) => m.refType != 'open')
      .map((m) => m.itemId)
      .toSet();

  @override
  Future<int> itemCount() async => _items.length;

  @override
  Future<int> unreadableOutboxCount() async => 0;

  @override
  Future<void> enqueue(SyncOutboxEntry entry) async {
    _outbox.add(SyncOutboxEntry(
      id: ++_outboxSequence,
      entity: entry.entity,
      entityId: entry.entityId,
      action: entry.action,
      payload: entry.payload,
      createdAt: entry.createdAt,
      attempts: entry.attempts,
      lastError: entry.lastError,
      rev: entry.rev,
    ));
  }

  @override
  Future<List<SyncOutboxEntry>> pendingOutbox() async =>
      List<SyncOutboxEntry>.unmodifiable(_outbox);

  final Map<String, String> _sync = {};

  @override
  Future<void> clearOutboxEntry(int id) async {
    _outbox.removeWhere((entry) => entry.id == id);
  }

  @override
  Future<void> markOutboxAttempt(int id, String error) async {
    final index = _outbox.indexWhere((entry) => entry.id == id);
    if (index < 0) return;
    _outbox[index] = _outbox[index].withAttempt(error);
  }

  @override
  Future<String?> syncValue(String key) async => _sync[key];

  @override
  Future<void> setSyncValue(String key, String value) async {
    _sync[key] = value;
  }
}
