import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

/// Pass two of the audit: the cases that cost him money if they are wrong, and
/// that no existing test pins. Each one prints what actually happened, so the
/// finding is a fact and not an opinion.
void main() {
  late MemoryPharmacyStore store;

  setUp(() async {
    store = MemoryPharmacyStore();
    for (final item in shelf) {
      await store.upsertItem(item);
    }
    await store.upsertVendor(farmakan);
  });

  test('selling more boxes than are on the shelf', () async {
    final item = itemNamed('فولتارين إيمولجيل');
    final before = (await store.itemById(item.id))!.stripsOnHand;
    final result = await SaveSale(store: store, clock: () => saleAt)(SaleRequest(
      ticketId: 'OVER-1',
      shiftId: saleShiftId,
      cashierName: cashier,
      at: saleAt,
      lines: [SaleLineDraft(item: item, packs: before + 5)],
    ));
    final after = (await store.itemById(item.id))!;
    print('PROBE oversell: before=$before strips after=${after.stripsOnHand} '
        'packs=${after.stockPacks} units=${after.stockUnits} '
        'duplicate=${result.duplicate}');
    // Whatever it does, the shelf must not read as a negative stock he cannot
    // see, and the ticket must be the one he saw.
    expect(after.stripsOnHand, lessThan(before + 1),
        reason: 'stock moved by what he sold');
  });

  test('returning the same line twice', () async {
    final sale = SaveSale(store: store, clock: () => saleAt);
    final saved = await sale(SaleRequest(
      ticketId: 'RET-1',
      shiftId: saleShiftId,
      cashierName: cashier,
      at: saleAt,
      lines: [
        SaleLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 1),
        SaleLineDraft(item: itemNamed('كتافلام 50 مجم'), packs: 1),
      ],
    ));
    final ticket = saved.ticket;
    final itemId = ticket.lines.first.itemId;
    final stockBefore = (await store.itemById(itemId))!.stripsOnHand;

    final first = await ReturnSale(store: store)(ticket.id, lineIndexes: [0]);
    Object? second;
    try {
      await ReturnSale(store: store)(ticket.id, lineIndexes: [0]);
    } catch (error) {
      second = error;
    }
    final stockAfter = (await store.itemById(itemId))!.stripsOnHand;
    print('PROBE double return: first=${first.grandTotal.plain} '
        'second=${second == null ? 'PAID AGAIN' : 'refused'} '
        'stock=$stockBefore->$stockAfter '
        'tickets=${(await store.ticketsBetween('2000-01-01', '2030-01-01')).length}');
    // The second attempt must not hand money back twice for one line.
    expect(second, isNotNull, reason: 'a line comes back once');
    expect(stockAfter, stockBefore + first.lines.first.stripsSold,
        reason: 'the shelf took the line back once, not twice');
  });

  test('the same supplier invoice number twice', () async {
    final save = SavePurchase(store: store, clock: () => saleAt);
    final first = await save(PurchaseRequest(
      vendor: farmakan,
      invoiceCode: 'DUP-9',
      at: saleAt,
      lines: [PurchaseLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 2)],
    ));
    final second = await save(PurchaseRequest(
      vendor: farmakan,
      invoiceCode: 'DUP-9',
      at: saleAt,
      lines: [PurchaseLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 3)],
    ));
    print('PROBE duplicate invoice: first=${first.invoice.invoiceCode} '
        'second=${second.invoice.invoiceCode} '
        'count=${await store.purchaseCount()}');
    expect(await store.purchaseCount(), 2,
        reason: 'two invoices, whatever the numbers say');
  });
}
