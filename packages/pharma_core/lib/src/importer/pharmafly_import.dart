import '../models/item.dart';
import '../models/purchase.dart';
import '../models/sale.dart';
import '../money.dart';
import '../store/pharmacy_store.dart';
import 'tsv_stream.dart';

/// What the import did, counted from the rows it actually wrote.
class PharmaFlyImportResult {
  const PharmaFlyImportResult({
    required this.vendors,
    required this.tickets,
    required this.purchases,
    required this.salesTotal,
    required this.purchaseTotal,
    required this.unmatchedLines,
    required this.duplicateRows,
  });

  final int vendors;
  final int tickets;
  final int purchases;
  final Money salesTotal;
  final Money purchaseTotal;

  /// Lines whose item code is not in his catalog. They are kept with the name
  /// the invoice carries and are never guessed onto another item.
  final int unmatchedLines;

  /// Rows the store already had, which a second run leaves exactly as they
  /// were.
  final int duplicateRows;
}

/// Reads his old PharmaFly invoices into his own tables.
///
/// The payload is the export turned into one line per record, with every amount
/// already the piasters the app stores, every date its own digits, and the item
/// names and codes in one table at the top. Nothing is worked out again from
/// the catalog: the totals, the prices and the dates are his numbers.
///
/// Running it twice writes nothing the second time, so a half-finished import
/// can be started again without touching what is already there.
class PharmaFlyImporter {
  PharmaFlyImporter({
    required this.store,
    required this.items,
    this.batchSize = 2000,
  }) : _byCode = {for (final item in items) item.itemCode: item};

  final PharmacyStore store;
  final List<Item> items;
  final int batchSize;
  final Map<String, Item> _byCode;

  int _unmatched = 0;
  int _duplicates = 0;
  Money _sales = Money.zero;
  Money _purchases = Money.zero;

  /// How many rows have carried each number so far. His export has one
  /// purchase invoice number twice, and the second one is his money too: it
  /// gets its own id instead of being dropped as a duplicate.
  final Map<String, int> _seen = {};

  String _idFor(String prefix, String number) {
    final key = '$prefix:$number';
    final seen = (_seen[key] ?? 0) + 1;
    _seen[key] = seen;
    return seen == 1 ? '$prefix-$number' : '$prefix-$number#$seen';
  }

  /// [onProgress] is called after every batch with the section and how many
  /// rows of it are written, so a screen can show a real count.
  Future<PharmaFlyImportResult> run(
    Stream<String> chunks, {
    void Function(String section, int done)? onProgress,
  }) async {
    // The whole load is one transaction, and the lookup indexes stand aside
    // while it runs: they are rebuilt once at the end instead of being updated
    // 200,000 times. A failure rolls back both, so nothing is half-written.
    await store.setBulkIndexes(false);
    try {
      return await store.inTransaction(
          () => _load(chunks, onProgress: onProgress));
    } finally {
      await store.setBulkIndexes(true);
    }
  }

  Future<PharmaFlyImportResult> _load(
    Stream<String> chunks, {
    void Function(String section, int done)? onProgress,
  }) async {
    final vendors = <Vendor>[];
    final tickets = <PosTicket>[];
    final purchases = <PurchaseInvoice>[];
    final done = <String, int>{};
    final names = <String>[];

    // Read once, not once a batch: the old code re-read the whole table on
    // every flush, which is what made 49,250 tickets take minutes.
    final knownVendors = await store.knownVendorIds();
    final knownTickets = await store.knownTicketIds();
    final knownPurchases = await store.knownPurchaseIds();

    // The row whose lines are still arriving, held until the next record starts.
    List<String>? ticketFields;
    var ticketLines = <SaleLine>[];
    List<String>? purchaseFields;
    var purchaseLines = <PurchaseLine>[];

    void closeTicket() {
      if (ticketFields == null) return;
      final ticket = _ticket(ticketFields!, ticketLines, names);
      if (ticket.type == 'cash') _sales = _sales + ticket.grandTotal;
      tickets.add(ticket);
      ticketFields = null;
      ticketLines = <SaleLine>[];
    }

    void closePurchase() {
      if (purchaseFields == null) return;
      final invoice = _purchase(purchaseFields!, purchaseLines, names);
      _purchases = _purchases + invoice.grandTotal;
      purchases.add(invoice);
      purchaseFields = null;
      purchaseLines = <PurchaseLine>[];
    }

    final parser = TsvStream((fields) {
      switch (fields.first) {
        case 'N':
          names.add(unescapeField(fields.length > 1 ? fields[1] : ''));
        case 'v':
          closeTicket();
          closePurchase();
          vendors.add(_vendor(fields, names));
        case 't':
          closeTicket();
          closePurchase();
          ticketFields = fields;
        case 'L':
          if (ticketFields != null) {
            ticketLines.add(_saleLine(ticketFields![1], ticketLines.length,
                fields, names));
          }
        case 'p':
          closeTicket();
          closePurchase();
          purchaseFields = fields;
        case 'P':
          if (purchaseFields != null) {
            purchaseLines.add(_purchaseLine(purchaseFields![1],
                purchaseLines.length, fields, names));
          }
        case 'H':
          break;
      }
    });

    await for (final chunk in chunks) {
      parser.add(chunk);
      // Say where the reading has got to on every chunk, not only on every
      // flush: the counters are the only thing telling him it is alive.
      onProgress?.call('t', (done['t'] ?? 0) + tickets.length);
      onProgress?.call('p', (done['p'] ?? 0) + purchases.length);
      onProgress?.call('v', (done['v'] ?? 0) + vendors.length);
      if (vendors.length >= batchSize) {
        await _flushVendors(vendors, done, onProgress, knownVendors);
      }
      // Only rows that are already complete are flushed: the ticket whose
      // lines are still arriving keeps its place until its last line is in.
      if (tickets.length >= batchSize) {
        await _flushTickets(tickets, done, onProgress, knownTickets);
      }
      if (purchases.length >= batchSize) {
        await _flushPurchases(purchases, done, onProgress, knownPurchases);
      }
    }
    parser.close();
    closeTicket();
    closePurchase();
    await _flushVendors(vendors, done, onProgress, knownVendors);
    await _flushTickets(tickets, done, onProgress, knownTickets);
    await _flushPurchases(purchases, done, onProgress, knownPurchases);

    return PharmaFlyImportResult(
      vendors: done['v'] ?? 0,
      tickets: done['t'] ?? 0,
      purchases: done['p'] ?? 0,
      salesTotal: _sales,
      purchaseTotal: _purchases,
      unmatchedLines: _unmatched,
      duplicateRows: _duplicates,
    );
  }

  Future<void> _flushVendors(List<Vendor> rows, Map<String, int> done,
      void Function(String, int)? onProgress, Set<String> known) async {
    if (rows.isEmpty) return;
    _duplicates += await store.insertVendors(List.of(rows), known: known);
    done['v'] = (done['v'] ?? 0) + rows.length;
    onProgress?.call('v', done['v']!);
    rows.clear();
  }

  Future<void> _flushTickets(List<PosTicket> rows, Map<String, int> done,
      void Function(String, int)? onProgress, Set<String> known) async {
    if (rows.isEmpty) return;
    _duplicates += await store.insertTickets(List.of(rows), known: known);
    done['t'] = (done['t'] ?? 0) + rows.length;
    onProgress?.call('t', done['t']!);
    rows.clear();
  }

  Future<void> _flushPurchases(List<PurchaseInvoice> rows,
      Map<String, int> done, void Function(String, int)? onProgress,
      Set<String> known) async {
    if (rows.isEmpty) return;
    _duplicates += await store.insertPurchases(List.of(rows), known: known);
    done['p'] = (done['p'] ?? 0) + rows.length;
    onProgress?.call('p', done['p']!);
    rows.clear();
  }

  static String _field(List<String> fields, int index) =>
      index < fields.length ? fields[index] : '';

  static String _name(List<String> names, String index) {
    final i = int.tryParse(index);
    if (i == null || i < 0 || i >= names.length) return '';
    return names[i];
  }

  Vendor _vendor(List<String> fields, List<String> names) => Vendor(
        id: int.parse(_field(fields, 1)),
        name: _name(names, _field(fields, 2)).trim(),
        telephone: _name(names, _field(fields, 3)),
        tradeDiscountBasisPoints: _basisPoints(_field(fields, 4)),
        extraDiscountBasisPoints: _basisPoints(_field(fields, 5)),
        active: _field(fields, 6) == '1',
      );

  PosTicket _ticket(
      List<String> fields, List<SaleLine> lines, List<String> names) {
    final number = _field(fields, 1);
    final when = _When.parse(_field(fields, 2));
    final customer = _name(names, _field(fields, 12)).trim();
    return PosTicket(
      id: _idFor('pf', number),
      ticketNumber: number,
      type: _field(fields, 3) == 'R' ? 'return' : 'cash',
      date: when.date,
      time: when.time,
      createdAt: when.createdAt,
      shiftId: _int(_field(fields, 4), 1),
      cashierName: _name(names, _field(fields, 5)),
      lines: lines,
      subtotal: _money(_field(fields, 6)),
      discount: _money(_field(fields, 7)),
      grandTotal: _money(_field(fields, 8)),
      paidAmount: _money(_field(fields, 9)),
      changeAmount: _money(_field(fields, 10)),
      paymentMethod: 'cash',
      status: _field(fields, 11) == 'R' ? 'returned' : 'completed',
      customerName: customer.isEmpty ? null : customer,
      deliveryFee: _money(_field(fields, 13)),
    );
  }

  SaleLine _saleLine(
      String ticket, int index, List<String> fields, List<String> names) {
    final code = _name(names, _field(fields, 1));
    final item = _byCode[code];
    if (item == null) _unmatched++;
    final lineTotal = _money(_field(fields, 6));
    final discount = _money(_field(fields, 7));
    final unit = _money(_field(fields, 8));
    final name = _name(names, _field(fields, 2));
    return SaleLine(
      id: 'pf-$ticket-$index',
      itemId: item?.id ?? 0,
      name: name.isEmpty ? (item?.name ?? '') : name,
      itemCode: code,
      parts: _int(_field(fields, 3), 1),
      packs: _int(_field(fields, 4), 0),
      units: _int(_field(fields, 5), 0),
      salesPrice: unit,
      unitPrice: unit,
      discountBasisPoints: 0,
      subtotal: lineTotal + discount,
      discount: discount,
      lineTotal: lineTotal,
      expiryDate: '',
      costPrice: Money.zero,
    );
  }

  PurchaseInvoice _purchase(
      List<String> fields, List<PurchaseLine> lines, List<String> names) {
    final number = _field(fields, 1);
    final received = _field(fields, 5);
    final notes = _name(names, _field(fields, 12)).trim();
    return PurchaseInvoice(
      id: _idFor('pf-p', number),
      invoiceCode: number,
      vendorId: _int(_field(fields, 3), 0),
      vendorName: _name(names, _field(fields, 4)),
      invoiceDate: _When.parse(_field(fields, 2)).rawDate,
      time: _When.parse(received).time,
      lines: lines,
      subtotal: _money(_field(fields, 6)),
      taxTotal: _money(_field(fields, 7)),
      discountTotal: _money(_field(fields, 8)),
      grandTotal: _money(_field(fields, 9)),
      status: _field(fields, 10) == 'R' ? 'returned' : 'received',
      extraCosts: _money(_field(fields, 11)),
      notes: notes.isEmpty ? null : notes,
    );
  }

  PurchaseLine _purchaseLine(
      String invoice, int index, List<String> fields, List<String> names) {
    final code = _name(names, _field(fields, 1));
    final item = _byCode[code];
    if (item == null) _unmatched++;
    final lineTotal = _money(_field(fields, 12));
    final name = _name(names, _field(fields, 2));
    return PurchaseLine(
      id: 'pf-p$invoice-$index',
      itemId: item?.id ?? 0,
      name: name.isEmpty ? (item?.name ?? '') : name,
      itemCode: code,
      parts: _int(_field(fields, 3), 1),
      packs: _int(_field(fields, 4), 0),
      units: _int(_field(fields, 5), 0),
      bonus: _int(_field(fields, 6), 0),
      salesPrice: _money(_field(fields, 7)),
      costPrice: _moneyText(_name(names, _field(fields, 8))),
      tradeDiscountBasisPoints: _basisPoints(_field(fields, 9)),
      extraDiscountBasisPoints: _basisPoints(_field(fields, 10)),
      tax: _money(_field(fields, 11)),
      lineTotal: lineTotal,
      expiryDate: _name(names, _field(fields, 13)),
      discountAmount: Money.zero,
      grossValue: lineTotal,
    );
  }

  static int _int(String text, int fallback) =>
      int.tryParse(text.trim()) ?? fallback;

  static Money _money(String text) => Money(_int(text, 0));

  /// The one place the file wrote more than two decimals. It is rounded the
  /// same way the app rounded it before, on the value the file carries.
  static Money _moneyText(String text) {
    final value = double.tryParse(text.trim());
    if (value == null) return Money.zero;
    return Money.parse(value.toStringAsFixed(2));
  }

  /// The file carries a discount as a percent number; the app keeps hundredths
  /// of a percent.
  static int _basisPoints(String text) {
    final number = double.tryParse(text.trim()) ?? 0.0;
    return (number * 100).round();
  }
}

/// A date in the payload: fourteen digits, eight for a date with no time, or a
/// `Z` followed by the row's original text when the export wrote something
/// unusual (one ticket carries a UTC stamp).
class _When {
  const _When(this.date, this.time, this.createdAt, this.rawDate);

  final String date;
  final String time;
  final String createdAt;
  final String rawDate;

  static const _empty = _When('', '', '', '');

  static _When parse(String field) {
    if (field.isEmpty || field == '0') return _empty;
    if (field.startsWith('Z')) {
      final raw = field.substring(1);
      final when = DateTime.tryParse(raw);
      if (when == null) return _When('', '', raw, raw);
      return _When(_dmy(when), _hm(when), raw, raw);
    }
    if (field.length == 8) {
      final y = field.substring(0, 4);
      final m = field.substring(4, 6);
      final d = field.substring(6, 8);
      return _When('$d/$m/$y', '', '$y-$m-${d}T00:00:00', '$y-$m-$d');
    }
    if (field.length == 14) {
      final y = field.substring(0, 4);
      final m = field.substring(4, 6);
      final d = field.substring(6, 8);
      final h = field.substring(8, 10);
      final mi = field.substring(10, 12);
      final s = field.substring(12, 14);
      return _When('$d/$m/$y', '$h:$mi', '$y-$m-${d}T$h:$mi:$s', '$y-$m-$d');
    }
    return _empty;
  }

  static String _dmy(DateTime when) =>
      '${when.day.toString().padLeft(2, '0')}/'
      '${when.month.toString().padLeft(2, '0')}/${when.year}';

  static String _hm(DateTime when) =>
      '${when.hour.toString().padLeft(2, '0')}:'
      '${when.minute.toString().padLeft(2, '0')}';
}
