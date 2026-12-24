import 'package:pharma_core/pharma_core.dart';

import 'stock_file.dart';

/// His whole catalog, loaded once into the store: 14,183 items with their
/// parts, their barcodes, their stock as boxes plus loose units, and his own
/// reorder point. A row already in the store under the same item code is
/// written over by the catalog, because the catalog is the reference; a row
/// the catalog does not know is left alone.
Future<void> loadStock(PharmacyStore store) async {
  final settings = await store.appSettings();
  if (settings['stock.v6'] == 'done') return;

  final rows = await loadStockFile();
  final existing = await store.allItems();
  final byCode = {for (final item in existing) item.itemCode: item};
  var nextId = existing.fold<int>(
          0, (int top, Item item) => item.id > top ? item.id : top) +
      1;

  final writes = <Item>[];
  for (final row in rows) {
    final match = byCode[row.itemCode];
    writes.add(row.copyWith(id: match?.id ?? nextId++));
  }
  await store.replaceItems(writes);
  await store.setAppSetting('stock.v6', 'done');
}

/// The demo shelf for the browser test build and a brand-new install: twenty
/// items from the shop's own list, five suppliers, and a day of tickets so
/// every screen has something real to show. It only runs on an empty store,
/// never over real data.
Future<void> seedIfEmpty(PharmacyStore store) async {
  final existing = await store.allItems();
  if (existing.isNotEmpty) return;

  // name, cost, public, packs on shelf, order limit, expiry
  const rows = <(String, String, String, int, int, String)>[
    ('أوجمنتين 1 جم', '62.00', '87.50', 24, 10, '2027-09-30'),
    ('كتافلام 50 مجم', '17.50', '24.00', 18, 20, '2027-03-31'),
    ('فولتارين إيمولجيل', '33.00', '46.00', 9, 10, '2027-02-28'),
    ('سيتال 500 مجم', '8.50', '12.50', 31, 26, '2026-12-31'),
    ('زوركال 10 مجم', '14.00', '19.50', 0, 6, '2027-06-30'),
    ('أموكسيسيلين 500 مجم', '21.00', '29.00', 5, 15, '2027-03-05'),
    ('كونجستال', '11.00', '16.00', 4, 12, '2027-01-15'),
    ('بروفين 400 مجم', '9.00', '13.50', 2, 8, '2027-01-28'),
    ('أوميبرازول 20 مجم', '18.00', '25.00', 3, 10, '2027-05-31'),
    ('كلاريتين 10 مجم', '12.00', '17.50', 7, 15, '2027-04-30'),
    ('نيوروتون 800', '95.00', '120.00', 6, 4, '2027-08-31'),
    ('أوميجا 3', '48.00', '65.00', 10, 5, '2027-07-31'),
    ('فيتامين د 5000', '42.00', '60.00', 8, 5, '2027-10-31'),
    ('شراب حديد', '55.00', '85.00', 5, 4, '2027-02-10'),
    ('لوسيون كالاميل', '30.00', '45.00', 9, 5, '2027-11-30'),
    ('بيتادين مرهم', '20.00', '30.00', 12, 6, '2027-12-31'),
    ('بنادول اكسترا', '15.00', '22.00', 40, 20, '2028-01-31'),
    ('ديكلوفيناك جل', '26.00', '38.00', 11, 8, '2027-09-30'),
    ('فيتامين سي فوار', '19.00', '28.00', 22, 12, '2027-05-31'),
    ('مضاد حيوي شراب', '24.00', '34.00', 3, 10, '2027-01-05'),
  ];

  var id = 1;
  for (final row in rows) {
    await store.upsertItem(Item(
      id: id,
      itemCode: '1000${id.toString().padLeft(2, '0')}',
      name: row.$1,
      parts: 10,
      salesPrice: Money.parse(row.$3),
      costPrice: Money.parse(row.$2),
      stockPacks: row.$4,
      minStockAlert: row.$5,
      expiryDate: row.$6,
    ));
    id++;
  }

  const suppliers = <(String, String)>[
    ('ابن سينا للتوزيع', '0223456789'),
    ('النهدي للتوزيع', '0227654321'),
    ('المتحدة للأدوية', '0233445566'),
    ('فارما أوفرسيز', '0234556677'),
    ('الشفاء', '0222334455'),
  ];
  var vendorId = 1;
  for (final supplier in suppliers) {
    await store.upsertVendor(Vendor(
      id: vendorId,
      name: supplier.$1,
      shortname: supplier.$1.split(' ').first,
      telephone: supplier.$2,
      minimumOrder: const Money(150000),
      paymentTermsDays: 30,
    ));
    vendorId++;
  }

  final items = await store.allItems();
  final now = DateTime.now();
  String day(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Future<void> sell({
    required String id,
    required String time,
    required DateTime date,
    required List<(int, int)> lines,
    String? name,
    String? phone,
  }) async {
    final priced = <SaleLine>[];
    for (final line in lines) {
      priced.add(SaleLine.price(
        id: '$id-${line.$1}',
        item: items.firstWhere((item) => item.id == line.$1),
        packs: line.$2,
      ));
    }
    final subtotal = priced.fold(
        Money.zero, (Money sum, SaleLine line) => sum + line.lineTotal);
    await store.insertTicketIfAbsent(PosTicket(
      id: id,
      ticketNumber: id,
      type: 'cash',
      date: day(date),
      time: time,
      createdAt: day(date),
      shiftId: 1,
      cashierName: 'محمد',
      lines: priced,
      subtotal: subtotal,
      discount: Money.zero,
      grandTotal: subtotal,
      paidAmount: subtotal,
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
      customerName: name,
      customerPhone: phone,
    ));
  }

  // Two of the counter's regulars saved by hand, so العملاء shows a record a
  // ticket did not have to create.
  await store.upsertCustomer(Customer(
    id: 1,
    name: 'أحمد سعيد',
    phone: '0100 123 4567',
    note: 'بياخد الدوا الشهري',
    createdAt: day(now.subtract(const Duration(days: 140))),
  ));
  await store.upsertCustomer(Customer(
    id: 2,
    name: 'منى فتحي',
    phone: '0111 884 2019',
    note: 'حساسية من البنسلين',
    createdAt: day(now.subtract(const Duration(days: 90))),
  ));

  await sell(
    id: 's1',
    time: '09:12',
    date: now,
    name: 'أحمد سعيد',
    phone: '0100 123 4567',
    lines: [(1, 2), (4, 1)],
  );
  await sell(
    id: 's2',
    time: '10:40',
    date: now,
    name: 'منى فتحي',
    phone: '0111 884 2019',
    lines: [(17, 3), (3, 1)],
  );
  await sell(
    id: 's3',
    time: '11:25',
    date: now,
    name: 'أحمد سعيد',
    phone: '0100 123 4567',
    lines: [(18, 2)],
  );
  await sell(
    id: 's4',
    time: '13:05',
    date: now,
    name: 'كريم عبد الله',
    phone: '0122 771 5540',
    lines: [(2, 2), (10, 1)],
  );
  await sell(
    id: 's5',
    time: '14:20',
    date: now,
    name: 'سارة حسن',
    phone: '0106 339 8120',
    lines: [(19, 1), (16, 2)],
  );
  await sell(
    id: 's6',
    time: '16:02',
    date: now,
    lines: [(5, 1), (9, 1)],
  );
  // Older tickets, so الأصناف الواقفة and العملاء have history.
  await sell(
    id: 's7',
    time: '12:10',
    date: now.subtract(const Duration(days: 100)),
    name: 'كريم عبد الله',
    phone: '0122 771 5540',
    lines: [(1, 1), (4, 2)],
  );
  await sell(
    id: 's8',
    time: '17:45',
    date: now.subtract(const Duration(days: 95)),
    name: 'نهى سمير',
    phone: '0109 552 6671',
    lines: [(17, 2)],
  );

  // The ledger behind those balances, so حركة الصنف on an item has rows that
  // add up to the number on its page: every item opens with its own balance,
  // and the first item carries a short history that still ends at 24 packs.
  final ledger = <StockMovement>[];
  var movement = 0;
  for (final item in items) {
    if (item.id == 1) continue;
    ledger.add(StockMovement(
      id: 'seed-m${++movement}',
      itemId: item.id,
      refType: 'open',
      refId: 'open-${item.id}',
      packsDelta: item.stockPacks,
      unitsDelta: 0,
      at: '2026-12-01T09:00:00',
      reason: 'رصيد افتتاحي',
    ));
  }
  ledger.addAll(const [
    StockMovement(
      id: 'seed-m101',
      itemId: 1,
      refType: 'open',
      refId: 'open-1',
      packsDelta: 20,
      unitsDelta: 0,
      at: '2026-12-01T09:00:00',
      reason: 'رصيد افتتاحي',
    ),
    StockMovement(
      id: 'seed-m102',
      itemId: 1,
      refType: 'purchase',
      refId: 'seed-invoice-87774',
      packsDelta: 10,
      unitsDelta: 0,
      at: '2026-12-17T11:20:00',
      reason: 'فاتورة مورد 87774',
    ),
    StockMovement(
      id: 'seed-m103',
      itemId: 1,
      refType: 'sale',
      refId: 'seed-ticket-4821',
      packsDelta: -4,
      unitsDelta: 0,
      at: '2026-12-17T13:12:00',
      reason: 'فاتورة بيع 4821',
    ),
    StockMovement(
      id: 'seed-m104',
      itemId: 1,
      refType: 'sale',
      refId: 'seed-ticket-4824',
      packsDelta: -2,
      unitsDelta: 0,
      at: '2026-12-17T14:01:00',
      reason: 'فاتورة بيع 4824',
    ),
  ]);
  await store.recordStockMovements(ledger);

  // Two supplier invoices so فواتير المشتريات has something to find: the one
  // that brought the ten boxes on 17/12 (it matches the ledger above), and an
  // older one from September that is already inside the opening balance.
  PurchaseInvoice invoice({
    required String id,
    required String code,
    required int vendorId,
    required String vendorName,
    required String date,
    required Item item,
    required int boxes,
  }) {
    final line = PurchaseLine.price(
      id: '$id-l1',
      item: item,
      packs: boxes,
      expiryDate: item.expiryDate,
    );
    return PurchaseInvoice(
      id: id,
      invoiceCode: code,
      vendorId: vendorId,
      vendorName: vendorName,
      invoiceDate: date,
      time: '11:20',
      lines: [line],
      subtotal: line.lineTotal,
      taxTotal: Money.zero,
      discountTotal: Money.zero,
      grandTotal: line.lineTotal,
      status: 'received',
    );
  }

  final ogmentin = items.firstWhere((item) => item.id == 1);
  final cataflam = items.firstWhere((item) => item.id == 2);
  await store.insertPurchaseIfAbsent(invoice(
    id: 'seed-invoice-87774',
    code: '87774',
    vendorId: 1,
    vendorName: 'ابن سينا للتوزيع',
    date: '2026-12-17',
    item: ogmentin,
    boxes: 10,
  ));
  await store.insertPurchaseIfAbsent(invoice(
    id: 'seed-invoice-87701',
    code: '87701',
    vendorId: 2,
    vendorName: 'النهدي للتوزيع',
    date: '2026-09-08',
    item: cataflam,
    boxes: 20,
  ));
}


/// The demo rows, named one by one. Nothing here is matched by shape: an item
/// is only the seed's if it still carries the seed's id, code, name and cost,
/// so anything he touched stays exactly where it is.
const List<(int, String, String, String)> _seedItems = [
  (1, '100001', 'أوجمنتين 1 جم', '62.00'),
  (2, '100002', 'كتافلام 50 مجم', '17.50'),
  (3, '100003', 'فولتارين إيمولجيل', '33.00'),
  (4, '100004', 'سيتال 500 مجم', '8.50'),
  (5, '100005', 'زوركال 10 مجم', '14.00'),
  (6, '100006', 'أموكسيسيلين 500 مجم', '21.00'),
  (7, '100007', 'كونجستال', '11.00'),
  (8, '100008', 'بروفين 400 مجم', '9.00'),
  (9, '100009', 'أوميبرازول 20 مجم', '18.00'),
  (10, '100010', 'كلاريتين 10 مجم', '12.00'),
  (11, '100011', 'نيوروتون 800', '95.00'),
  (12, '100012', 'أوميجا 3', '48.00'),
  (13, '100013', 'فيتامين د 5000', '42.00'),
  (14, '100014', 'شراب حديد', '55.00'),
  (15, '100015', 'لوسيون كالاميل', '30.00'),
  (16, '100016', 'بيتادين مرهم', '20.00'),
  (17, '100017', 'بنادول اكسترا', '15.00'),
  (18, '100018', 'ديكلوفيناك جل', '26.00'),
  (19, '100019', 'فيتامين سي فوار', '19.00'),
  (20, '100020', 'مضاد حيوي شراب', '24.00'),
];

const List<(int, String)> _seedVendors = [
  (1, 'ابن سينا للتوزيع'),
  (2, 'النهدي للتوزيع'),
  (3, 'المتحدة للأدوية'),
  (4, 'فارما أوفرسيز'),
  (5, 'الشفاء'),
];

const List<String> _seedTickets = ['s1', 's2', 's3', 's4', 's5', 's6', 's7', 's8'];
const List<String> _seedInvoices = ['seed-invoice-87774', 'seed-invoice-87701'];
const List<int> _seedCustomers = [1, 2];

/// Takes the demo shelf out of a phone that already has it, and leaves
/// everything else alone. Returns the names of seed rows that were edited since
/// they were written, which are kept.
/// The seed rows are removed once and never again: on a shop that has been
/// running for a day there is nothing left to clear, and the check itself used
/// to read the whole history — 49,250 tickets — before the app could paint.
Future<void> clearSeedOnce(PharmacyStore store) async {
  final settings = await store.appSettings();
  if (settings['seed.cleared'] == 'done') return;
  // Nothing from the demo shelf is in this shop: no need to walk 49,250
  // tickets to prove it. The demo tickets carry the ids s1 to s8 and nothing
  // else ever does, so eight key lookups answer the question that used to cost
  // five seconds on a desktop and half a minute on a phone.
  var shelfPresent = false;
  for (final id in _seedTickets) {
    if (await store.ticketById(id) != null) {
      shelfPresent = true;
      break;
    }
  }
  if (!shelfPresent) {
    await store.setAppSetting('seed.cleared', 'done');
    return;
  }
  await clearSeed(store);
  await store.setAppSetting('seed.cleared', 'done');
}

Future<List<String>> clearSeed(PharmacyStore store) async {
  final kept = <String>[];

  // What his own papers point at. A seed row that one of these references is
  // his now, whatever it looks like, and it stays.
  final now = DateTime.now();
  final to = '${now.year.toString().padLeft(4, '0')}-'
      '${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';
  final tickets = await store.ticketsBetween('2000-01-01', to);
  final invoices = await store.purchasesBetween('2000-01-01', to);

  final usedItems = <int>{};
  for (final ticket in tickets) {
    if (_seedTickets.contains(ticket.id)) continue;
    for (final line in ticket.lines) {
      usedItems.add(line.itemId);
    }
  }
  for (final invoice in invoices) {
    if (_seedInvoices.contains(invoice.id)) continue;
    for (final line in invoice.lines) {
      usedItems.add(line.itemId);
    }
  }
  final usedVendors = <int>{};
  for (final invoice in invoices) {
    if (_seedInvoices.contains(invoice.id)) continue;
    usedVendors.add(invoice.vendorId);
  }

  final items = await store.allItems();
  final itemIds = <int>[];
  for (final seed in _seedItems) {
    Item? match;
    for (final item in items) {
      if (item.id == seed.$1) match = item;
    }
    if (match == null) continue;
    if (usedItems.contains(seed.$1)) {
      kept.add(match.name);
      continue;
    }
    if (match.itemCode == seed.$2 &&
        match.name == seed.$3 &&
        match.costPrice == Money.parse(seed.$4)) {
      itemIds.add(seed.$1);
    } else {
      kept.add(match.name);
    }
  }

  final vendors = await store.vendors();
  final vendorIds = <int>[];
  for (final seed in _seedVendors) {
    Vendor? match;
    for (final vendor in vendors) {
      if (vendor.id == seed.$1) match = vendor;
    }
    if (match == null) continue;
    if (usedVendors.contains(seed.$1)) {
      kept.add(match.name);
      continue;
    }
    if (match.name == seed.$2) {
      vendorIds.add(seed.$1);
    } else {
      kept.add(match.name);
    }
  }

  final customers = await store.customers();
  final customerIds = <int>[];
  for (final id in _seedCustomers) {
    Customer? match;
    for (final customer in customers) {
      if (customer.id == id) match = customer;
    }
    if (match == null) continue;
    final seeded = (id == 1 && match.name == 'أحمد سعيد') ||
        (id == 2 && match.name == 'منى فتحي');
    if (seeded) {
      customerIds.add(id);
    } else {
      kept.add(match.name);
    }
  }

  final movements = <String>[];
  for (var i = 1; i <= 19; i++) {
    movements.add('seed-m$i');
  }
  movements.addAll(['seed-m101', 'seed-m102', 'seed-m103', 'seed-m104']);

  await store.removeSeedRows(
    itemIds: itemIds,
    vendorIds: vendorIds,
    ticketIds: _seedTickets,
    invoiceIds: _seedInvoices,
    movementIds: movements,
    customerIds: customerIds,
  );
  return kept;
}
