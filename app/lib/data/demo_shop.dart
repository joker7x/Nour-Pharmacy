import 'dart:math';

import 'package:pharma_core/pharma_core.dart';

/// The browser's shop: invented medicines, invented suppliers, invented
/// customers, invented money. Not one row of his.
///
/// It exists so the demo link can show what a full shop looks like — search
/// across thousands of rows, a busy invoice list, a month of movement, a shelf
/// at real density — without a single real price or invoice leaving his phone.
/// It is built here, at runtime, and never shipped as a file: there is no asset
/// to download and nothing to leak.
const List<String> _firsts = [
  'نوفا',
  'ريزو',
  'كلارا',
  'زيتا',
  'لومي',
  'تيرا',
  'سولفا',
  'ميدا',
  'كوردا',
  'فارما',
  'بيتا',
  'ديلتا',
];

const List<String> _seconds = [
  'لين',
  'فين',
  'ميد',
  'زول',
  'تاف',
  'بين',
  'رول',
  'سان',
  'تيل',
  'دور',
  'كار',
  'مور',
];

const List<String> _forms = [
  '500 مجم',
  '250 مجم',
  '10 مجم',
  'شراب',
  'كبسولات',
  'مرهم',
  'قطرة',
  'فوار',
  'لبوس',
  'كريم',
];

const List<String> _companies = [
  'شركة النيل للأدوية',
  'مصنع الدلتا',
  'فارما ميد',
  'مجموعة الشفاء',
  'التوفيق فارما',
  'شركة الأمل',
];

const List<String> _supplierNames = [
  'ابن سينا للتوزيع',
  'النور للأدوية',
  'المصرية للتجارة',
  'الشروق للتوزيع',
  'أبو الهول فارما',
  'الوفاء للتوريدات',
];

const List<String> _customerNames = [
  'أحمد سمير',
  'منى عبد الله',
  'مصطفى كامل',
  'هالة فؤاد',
  'كريم يوسف',
  'سارة مجدي',
  'عمرو حسن',
  'نادية رشاد',
];

const List<String> _expenseNotes = [
  'توصيل أوردر',
  'شاي ومياه',
  'صيانة التكييف',
  'طلبية بوفيه',
  'بنزين',
  'نظافة المحل',
];

/// Builds the whole demo shop into an empty in-memory store.
Future<void> seedDemoShop(PharmacyStore store, {DateTime? now}) async {
  final today = now ?? DateTime.now();
  final random = Random(7);

  // ---- the shelf: 600 invented items, so search and filters have something
  // to work on. A third of them are below their own limit, a few are expired
  // or nearly, and some have never moved.
  final items = <Item>[];
  for (var i = 1; i <= 600; i++) {
    final first = _firsts[random.nextInt(_firsts.length)];
    final second = _seconds[random.nextInt(_seconds.length)];
    final form = _forms[random.nextInt(_forms.length)];
    final cost = 800 + random.nextInt(9000);
    final parts = 1 + random.nextInt(10);
    final stock = random.nextInt(60);
    final expiry = today
        .add(Duration(days: -40 + random.nextInt(760)))
        .toIso8601String()
        .substring(0, 10);
    items.add(Item(
      id: i,
      itemCode: '${7000000000000 + i}',
      name: '$first$second $form',
      commercialName: '$first $second',
      company: _companies[random.nextInt(_companies.length)],
      parts: parts,
      salesPrice: Money(cost + 400 + random.nextInt(3500)),
      costPrice: Money(cost),
      stockPacks: stock,
      stockUnits: random.nextInt(parts),
      minStockAlert: 10 + random.nextInt(20),
      expiryDate: expiry,
      barcodes: ['${7000000000000 + i}'],
      matchState: 'باركود',
      updatedAt: today.toIso8601String(),
    ));
  }
  await store.replaceItems(items);
  // Its own name, so nothing on the page reads as his shop.
  await store.setAppSetting('shop_name', 'صيدلية تجريبية');

  // ---- suppliers and customers
  final vendors = <Vendor>[];
  for (var i = 1; i <= _supplierNames.length; i++) {
    vendors.add(Vendor(
      id: i,
      name: _supplierNames[i - 1],
      shortname: _supplierNames[i - 1].split(' ').first,
      telephone: '02${20000000 + i * 1111}',
      tradeDiscountBasisPoints: random.nextInt(6) * 100,
      minimumOrder: Money(50000 + random.nextInt(150000)),
    ));
  }
  await store.insertVendors(vendors);
  for (var i = 1; i <= _customerNames.length; i++) {
    await store.upsertCustomer(Customer(
      id: i,
      name: _customerNames[i - 1],
      phone: '010${10000000 + i * 1234}',
    ));
  }

  // ---- a month of tickets: 340 of them, spread over the counter's hours,
  // priced from the shelf so every line multiplies out.
  var ticketNumber = 1000;
  for (var day = 29; day >= 0; day--) {
    final date = today.subtract(Duration(days: day));
    final key = _day(date);
    final count = 6 + random.nextInt(10);
    for (var n = 0; n < count; n++) {
      ticketNumber += 1;
      final lineCount = 1 + random.nextInt(3);
      final lines = <SaleLine>[];
      for (var l = 0; l < lineCount; l++) {
        final item = items[random.nextInt(items.length)];
        final packs = 1 + random.nextInt(2);
        lines.add(SaleLine.price(
            id: 'demo-$ticketNumber-$l', item: item, packs: packs));
      }
      final subtotal =
          lines.fold<Money>(Money.zero, (sum, line) => sum + line.lineTotal);
      final hour = 9 + random.nextInt(13);
      final movements = <StockMovement>[];
      for (var l = 0; l < lines.length; l++) {
        final line = lines[l];
        movements.add(StockMovement(
          id: 'demo-mv-$ticketNumber-$l',
          itemId: line.itemId,
          refType: 'sale',
          refId: 'demo-$key-$ticketNumber',
          packsDelta: -line.packs,
          unitsDelta: -line.units,
          at: '$key ${hour.toString().padLeft(2, '0')}:00',
        ));
      }
      await store.insertTicketIfAbsent(PosTicket(
        id: 'demo-$key-$ticketNumber',
        ticketNumber: '$ticketNumber',
        type: 'cash',
        date: key,
        time: '${hour.toString().padLeft(2, '0')}:'
            '${random.nextInt(60).toString().padLeft(2, '0')}',
        createdAt: '$key ${hour.toString().padLeft(2, '0')}:00',
        shiftId: 1,
        cashierName: 'محمد',
        lines: lines,
        subtotal: subtotal,
        discount: Money.zero,
        grandTotal: subtotal,
        paidAmount: subtotal,
        changeAmount: Money.zero,
        paymentMethod: 'cash',
        status: 'completed',
      ));
      await store.recordStockMovements(movements);
    }
    // Two named expenses a day, the way the drawer fills up.
    if (day % 3 == 0) {
      await store.insertExpenseIfAbsent(Expense(
        id: 'demo-exp-$key',
        date: key,
        time: '18:00',
        amount: Money(2000 + random.nextInt(20000)),
        kind: 'general',
        note: _expenseNotes[random.nextInt(_expenseNotes.length)],
      ));
    }
  }

  // ---- two supplier invoices
  for (var v = 1; v <= 2; v++) {
    final vendor = vendors[v - 1];
    final lines = <PurchaseLine>[];
    for (var l = 0; l < 4; l++) {
      final item = items[random.nextInt(items.length)];
      lines.add(PurchaseLine.price(
          id: 'demo-line-$v-$l',
          item: item,
          packs: 2 + random.nextInt(8)));
    }
    final total =
        lines.fold<Money>(Money.zero, (sum, line) => sum + line.lineTotal);
    await store.insertPurchaseIfAbsent(PurchaseInvoice(
      id: 'demo-inv-$v',
      invoiceCode: 'D-${400 + v}',
      vendorId: vendor.id,
      vendorName: vendor.name,
      invoiceDate: _day(today.subtract(Duration(days: v * 2))),
      time: '11:00',
      lines: lines,
      subtotal: total,
      taxTotal: Money.zero,
      discountTotal: Money.zero,
      grandTotal: total,
      status: 'received',
    ));
  }

  // ---- a few shortages, and a closed shift yesterday so the drawer opens on
  // a real number
  for (var i = 0; i < 6; i++) {
    final item = items[random.nextInt(items.length)];
    await store.insertShortageNoteIfAbsent(ShortageNote(
      id: 'demo-note-$i',
      date: _day(today),
      time: '1${i}:00',
      name: item.name,
      itemId: item.id,
      quantity: 1 + random.nextInt(4),
    ));
  }
  final yesterday = today.subtract(const Duration(days: 1));
  await store.insertShiftIfAbsent(Shift(
    id: 'shift-${_day(yesterday)}',
    number: 12,
    date: _day(yesterday),
    openedAt: '09:00',
    closedAt: '23:10',
    cashierName: 'محمد',
    sales: Money(348000),
    returns: Money.zero,
    expenses: Money(41000),
    expected: Money(124000),
    counted: Money(124000),
    opening: Money(20000),
  ));
}

String _day(DateTime at) =>
    '${at.year.toString().padLeft(4, '0')}-'
    '${at.month.toString().padLeft(2, '0')}-'
    '${at.day.toString().padLeft(2, '0')}';
