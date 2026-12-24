import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

/// The offline replay gate: the same sale submitted twice must land once.
void main() {
  test('submitting the same sale twice posts one ticket and one stock movement set',
      () async {
    final store = MemoryPharmacyStore(items: shelf, vendors: [farmakan]);
    final saveSale = SaveSale(store: store, clock: () => saleAt);

    final request = SaleRequest(
      ticketId: 'TICKET-FIXED-1',
      shiftId: saleShiftId,
      cashierName: cashier,
      at: saleAt,
      lines: [
        SaleLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 2),
        SaleLineDraft(
            item: itemNamed('كتافلام 50 مجم'), packs: 1, discountBasisPoints: 1000),
        SaleLineDraft(item: itemNamed('فولتارين إيمولجيل'), packs: 1),
      ],
    );

    final first = await saveSale(request);
    final stockAfterFirst = (await store.itemById(1))!.stockPacks;

    final second = await saveSale(request);

    expect(first.duplicate, isFalse);
    expect(second.duplicate, isTrue);
    expect(second.ticket.grandTotal, Money.parse('242.60'));
    expect(await store.ticketCount(), 1);
    expect(await store.stockMovementCount(), 3);
    expect((await store.itemById(1))!.stockPacks, stockAfterFirst);
    expect((await store.itemById(1))!.stockPacks, 10);
    expect(await store.pendingOutbox(), hasLength(1));
  });

  test('a store that sees the movement twice still applies it once', () async {
    final store = MemoryPharmacyStore(items: shelf);
    const movement = StockMovement(
      id: 'M1',
      itemId: 1,
      refType: 'sale',
      refId: 'T1',
      packsDelta: -2,
      unitsDelta: 0,
      at: '2026-12-17T14:05:00.000',
    );

    await store.recordStockMovements([movement]);
    await store.recordStockMovements([movement]);
    await store.applyStockDeltas([
      const StockDelta(itemId: 1, packsDelta: -2, unitsDelta: 0),
    ]);

    expect(await store.stockMovementCount(), 1);
    expect((await store.itemById(1))!.stockPacks, 10);
  });

  test('a different ticket id is a different sale', () async {
    final store = MemoryPharmacyStore(items: shelf);
    final saveSale = SaveSale(store: store, clock: () => saleAt);
    SaleRequest request(String id) => SaleRequest(
          ticketId: id,
          shiftId: saleShiftId,
          cashierName: cashier,
          at: saleAt,
          lines: [SaleLineDraft(item: itemNamed('كتافلام 50 مجم'), packs: 1)],
        );

    await saveSale(request('A'));
    await saveSale(request('B'));

    expect(await store.ticketCount(), 2);
    expect((await store.itemById(2))!.stockPacks, 18);
  });
}
