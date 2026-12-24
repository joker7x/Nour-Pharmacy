import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/seed.dart';

/// The demo shelf belongs to the browser build. On a phone it is cleared by the
/// seed's own ids, and anything he edited is left alone.
MemoryPharmacyStore phoneWithSeed() {
  final store = MemoryPharmacyStore();
  return store;
}

Item seededItem(int id, String code, String name, String cost) => Item(
      id: id,
      itemCode: code,
      name: name,
      parts: 10,
      salesPrice: Money.parse('87.50'),
      costPrice: Money.parse(cost),
      stockPacks: 10,
      minStockAlert: 5,
      expiryDate: '2027-09-30',
    );

void main() {
  test('the seed rows go and his own rows stay', () async {
    final store = phoneWithSeed();
    // Two seed items exactly as the seed wrote them, one seed item he edited,
    // and one item of his own.
    await store.upsertItem(seededItem(1, '100001', 'أوجمنتين 1 جم', '62.00'));
    await store.upsertItem(seededItem(2, '100002', 'كتافلام 50 مجم', '17.50'));
    await store.upsertItem(seededItem(3, '100003', 'فولتارين إيمولجيل', '99.00'));
    await store.upsertItem(seededItem(41, '200041', 'دوا بتاعي', '12.00'));
    await store.upsertVendor(const Vendor(id: 1, name: 'ابن سينا للتوزيع'));
    await store.upsertVendor(const Vendor(id: 41, name: 'موردي'));

    final kept = await clearSeed(store);

    final items = await store.allItems();
    final names = items.map((item) => item.name).toList();
    expect(names, isNot(contains('أوجمنتين 1 جم')));
    expect(names, isNot(contains('كتافلام 50 مجم')));
    // Edited since the seed wrote it: kept, and named back.
    expect(names, contains('فولتارين إيمولجيل'));
    expect(kept, contains('فولتارين إيمولجيل'));
    // His own rows are never touched.
    expect(names, contains('دوا بتاعي'));

    final vendors = await store.vendors();
    expect(vendors.map((v) => v.name), isNot(contains('ابن سينا للتوزيع')));
    expect(vendors.map((v) => v.name), contains('موردي'));
  });

  test('a seed row his own paper points at is kept', () async {
    final store = phoneWithSeed();
    await store.upsertItem(seededItem(1, '100001', 'أوجمنتين 1 جم', '62.00'));
    await store.upsertItem(seededItem(2, '100002', 'كتافلام 50 مجم', '17.50'));
    await store.upsertVendor(const Vendor(id: 1, name: 'ابن سينا للتوزيع'));
    await store.upsertVendor(const Vendor(id: 2, name: 'النهدي للتوزيع'));

    // His own ticket sells item 1, and his own invoice buys from supplier 1.
    final items = await store.allItems();
    await store.insertTicketIfAbsent(PosTicket(
      id: 'his-ticket',
      ticketNumber: '1',
      type: 'cash',
      date: '2026-12-18',
      time: '10:00',
      createdAt: '2026-12-18',
      shiftId: 1,
      cashierName: 'محمد',
      lines: [SaleLine.price(id: 'his-1', item: items.first, packs: 1)],
      subtotal: Money.parse('87.50'),
      discount: Money.zero,
      grandTotal: Money.parse('87.50'),
      paidAmount: Money.parse('87.50'),
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
    ));
    final line = PurchaseLine.price(
        id: 'his-l1', item: items[1], packs: 2);
    await store.insertPurchaseIfAbsent(PurchaseInvoice(
      id: 'his-invoice',
      invoiceCode: 'X1',
      vendorId: 1,
      vendorName: 'ابن سينا للتوزيع',
      invoiceDate: '2026-12-18',
      time: '11:00',
      lines: [line],
      subtotal: line.lineTotal,
      taxTotal: Money.zero,
      discountTotal: Money.zero,
      grandTotal: line.lineTotal,
      status: 'received',
    ));

    final kept = await clearSeed(store);

    final names = (await store.allItems()).map((item) => item.name).toList();
    // Both items are referenced, so both stay and are named back.
    expect(names, contains('أوجمنتين 1 جم'));
    expect(names, contains('كتافلام 50 مجم'));
    expect(kept, contains('أوجمنتين 1 جم'));
    expect(kept, contains('كتافلام 50 مجم'));

    // The supplier his invoice came from stays; the other one goes.
    final vendors = (await store.vendors()).map((v) => v.name).toList();
    expect(vendors, contains('ابن سينا للتوزيع'));
    expect(vendors, isNot(contains('النهدي للتوزيع')));
    expect(kept, contains('ابن سينا للتوزيع'));
  });
}
