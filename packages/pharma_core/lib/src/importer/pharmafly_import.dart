import '../models/item.dart';
import '../models/purchase.dart';
import '../models/sale.dart';
import '../money.dart';
import '../store/pharmacy_store.dart';
import 'json_stream.dart';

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

/// Reads the PharmaFly export into his own tables.
///
/// Every row is written as it came: the totals, the prices and the dates are
/// his numbers from the file, never worked out again from the catalog. Running
/// it twice writes nothing the second time, so a half-finished import can be
/// started again without touching what is already there.
class PharmaFlyImporter {
  PharmaFlyImporter({
    required this.store,
    required this.items,
    this.batchSize = 500,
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
    final vendors = <Vendor>[];
    final tickets = <PosTicket>[];
    final purchases = <PurchaseInvoice>[];
    final done = <String, int>{};

    final parser = JsonObjectStream((section, object) {
      switch (section) {
        case 'v':
          vendors.add(_vendor(object));
        case 't':
          final ticket = _ticket(object);
          if (ticket.type == 'cash') _sales = _sales + ticket.grandTotal;
          tickets.add(ticket);
        case 'p':
          final invoice = _purchase(object);
          _purchases = _purchases + invoice.grandTotal;
          purchases.add(invoice);
      }
    });

    await for (final chunk in chunks) {
      parser.add(chunk);
      if (vendors.length >= batchSize) {
        await _flushVendors(vendors, done, onProgress);
      }
      if (tickets.length >= batchSize) {
        await _flushTickets(tickets, done, onProgress);
      }
      if (purchases.length >= batchSize) {
        await _flushPurchases(purchases, done, onProgress);
      }
    }
    await _flushVendors(vendors, done, onProgress);
    await _flushTickets(tickets, done, onProgress);
    await _flushPurchases(purchases, done, onProgress);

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
      void Function(String, int)? onProgress) async {
    if (rows.isEmpty) return;
    _duplicates += await store.insertVendors(List.of(rows));
    done['v'] = (done['v'] ?? 0) + rows.length;
    onProgress?.call('v', done['v']!);
    rows.clear();
  }

  Future<void> _flushTickets(List<PosTicket> rows, Map<String, int> done,
      void Function(String, int)? onProgress) async {
    if (rows.isEmpty) return;
    _duplicates += await store.insertTickets(List.of(rows));
    done['t'] = (done['t'] ?? 0) + rows.length;
    onProgress?.call('t', done['t']!);
    rows.clear();
  }

  Future<void> _flushPurchases(List<PurchaseInvoice> rows, Map<String, int> done,
      void Function(String, int)? onProgress) async {
    if (rows.isEmpty) return;
    _duplicates += await store.insertPurchases(List.of(rows));
    done['p'] = (done['p'] ?? 0) + rows.length;
    onProgress?.call('p', done['p']!);
    rows.clear();
  }

  Vendor _vendor(Map<String, dynamic> row) => Vendor(
        id: (row['id'] as num).toInt(),
        name: (row['n'] as String?)?.trim() ?? '',
        telephone: (row['tel'] as String?) ?? '',
        tradeDiscountBasisPoints: _basisPoints(row['td']),
        extraDiscountBasisPoints: _basisPoints(row['ed']),
        active: (row['a'] as num?)?.toInt() == 1,
      );

  PosTicket _ticket(Map<String, dynamic> row) {
    final number = '${row['no']}';
    final createdAt = '${row['dt'] ?? ''}';
    final when = DateTime.tryParse(createdAt);
    final lines = <SaleLine>[];
    var index = 0;
    for (final raw in (row['l'] as List? ?? const [])) {
      if (raw is! Map) continue;
      lines.add(_saleLine(number, index++, raw));
    }
    final customer = (row['cu'] as String?)?.trim() ?? '';
    return PosTicket(
      id: _idFor('pf', number),
      ticketNumber: number,
      type: row['ty'] == 'return' ? 'return' : 'cash',
      date: when == null ? '' : _dmy(when),
      time: when == null ? '' : _hm(when),
      createdAt: createdAt,
      shiftId: (row['sh'] as num?)?.toInt() ?? 1,
      cashierName: (row['ca'] as String?) ?? '',
      lines: lines,
      subtotal: _money(row['sub']),
      discount: _money(row['dis']),
      grandTotal: _money(row['gt']),
      paidAmount: _money(row['pd']),
      changeAmount: _money(row['ch']),
      paymentMethod: 'cash',
      status: row['st'] == 'returned' ? 'returned' : 'completed',
      customerName: customer.isEmpty ? null : customer,
      deliveryFee: _money(row['df']),
    );
  }

  SaleLine _saleLine(String ticket, int index, Map<dynamic, dynamic> raw) {
    final code = '${raw['c'] ?? ''}';
    final item = _byCode[code];
    if (item == null) _unmatched++;
    final lineTotal = _money(raw['t']);
    final discount = _money(raw['d']);
    final unit = _money(raw['up']);
    return SaleLine(
      id: 'pf-$ticket-$index',
      itemId: item?.id ?? 0,
      name: (raw['n'] as String?) ?? item?.name ?? '',
      itemCode: code,
      parts: (raw['pt'] as num?)?.toInt() ?? 1,
      packs: (raw['p'] as num?)?.toInt() ?? 0,
      units: (raw['u'] as num?)?.toInt() ?? 0,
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

  PurchaseInvoice _purchase(Map<String, dynamic> row) {
    final number = '${row['no']}';
    final lines = <PurchaseLine>[];
    var index = 0;
    for (final raw in (row['l'] as List? ?? const [])) {
      if (raw is! Map) continue;
      lines.add(_purchaseLine(number, index++, raw));
    }
    final received = '${row['r'] ?? ''}';
    final notes = (row['notes'] as String?)?.trim() ?? '';
    return PurchaseInvoice(
      id: _idFor('pf-p', number),
      invoiceCode: number,
      vendorId: (row['vid'] as num?)?.toInt() ?? 0,
      vendorName: (row['vn'] as String?) ?? '',
      invoiceDate: '${row['dt'] ?? ''}',
      time: received.length >= 16 ? received.substring(11, 16) : '',
      lines: lines,
      subtotal: _money(row['sub']),
      taxTotal: _money(row['tax']),
      discountTotal: _money(row['ed']),
      grandTotal: _money(row['gt']),
      status: row['st'] == 'returned' ? 'returned' : 'received',
      extraCosts: _money(row['ec']),
      notes: notes.isEmpty ? null : notes,
    );
  }

  PurchaseLine _purchaseLine(
      String invoice, int index, Map<dynamic, dynamic> raw) {
    final code = '${raw['c'] ?? ''}';
    final item = _byCode[code];
    if (item == null) _unmatched++;
    final lineTotal = _money(raw['t']);
    return PurchaseLine(
      id: 'pf-p$invoice-$index',
      itemId: item?.id ?? 0,
      name: (raw['n'] as String?) ?? item?.name ?? '',
      itemCode: code,
      parts: (raw['pt'] as num?)?.toInt() ?? 1,
      packs: (raw['p'] as num?)?.toInt() ?? 0,
      units: (raw['u'] as num?)?.toInt() ?? 0,
      bonus: (raw['b'] as num?)?.toInt() ?? 0,
      salesPrice: _money(raw['sp']),
      costPrice: _money(raw['cp']),
      tradeDiscountBasisPoints: _basisPoints(raw['td']),
      extraDiscountBasisPoints: _basisPoints(raw['ed']),
      tax: _money(raw['tx']),
      lineTotal: lineTotal,
      expiryDate: (raw['ex'] as String?) ?? '',
      discountAmount: Money.zero,
      grossValue: lineTotal,
    );
  }

  static Money _money(Object? value) {
    if (value is num) return Money.parse(value.toStringAsFixed(2));
    return Money.tryParse(value?.toString() ?? '') ?? Money.zero;
  }

  /// The file carries a discount as a percent number; the app keeps hundredths
  /// of a percent.
  static int _basisPoints(Object? value) {
    final number = value is num ? value.toDouble() : 0.0;
    return (number * 100).round();
  }

  static String _dmy(DateTime when) =>
      '${when.day.toString().padLeft(2, '0')}/'
      '${when.month.toString().padLeft(2, '0')}/${when.year}';

  static String _hm(DateTime when) =>
      '${when.hour.toString().padLeft(2, '0')}:'
      '${when.minute.toString().padLeft(2, '0')}';
}
