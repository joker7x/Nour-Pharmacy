import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/demo_shop.dart';

void main() {
  test('the demo shop is a shop: rows, and every ticket multiplies out',
      () async {
    final store = MemoryPharmacyStore(items: const [], vendors: const []);
    await seedDemoShop(store);

    final items = await store.allItems();
    expect(items.length, 600);
    final vendors = await store.vendors();
    final tickets = await store.ticketsBetween('2000-01-01', '2100-01-01');
    final invoices = await store.purchasesBetween('2000-01-01', '2100-01-01');
    // ignore: avoid_print
    print('items=${items.length} vendors=${vendors.length} '
        'tickets=${tickets.length} invoices=${invoices.length}');

    expect(tickets.length, greaterThan(250));
    final shortages = await store.shortageCount();
    final moved = await store.movedItemIds();
    final settings = await store.appSettings();
    // ignore: avoid_print
    print('shortages=$shortages moved=${moved.length} '
        'shop=${settings['shop_name']}');
    expect(shortages, greaterThan(10));
    expect(settings['shop_name'], 'صيدلية تجريبية');
    // The next invoice continues the shop's run of numbers instead of
    // restarting at 1 beside a ticket numbered 1331.
    final next = await store.nextTicketNumber('2026-12-24');
    final highest = tickets
        .map((t) => int.tryParse(t.ticketNumber ?? '') ?? 0)
        .reduce((a, b) => a > b ? a : b);
    // ignore: avoid_print
    print('next ticket=$next highest=$highest');
    expect(next, highest + 1);
    expect(invoices.length, 2);

    var sold = Money.zero;
    for (final t in tickets) {
      final sum = t.lines.fold<Money>(Money.zero, (a, l) => a + l.lineTotal);
      expect(t.grandTotal, sum, reason: 'ticket ${t.ticketNumber}');
      expect(t.paidAmount, t.grandTotal);
      sold += t.grandTotal;
    }
    var bought = Money.zero;
    for (final inv in invoices) {
      final sum = inv.lines.fold<Money>(Money.zero, (a, l) => a + l.lineTotal);
      expect(inv.grandTotal, sum);
      bought += inv.grandTotal;
    }
    // ignore: avoid_print
    print('sold=$sold bought=$bought');
  });
}
