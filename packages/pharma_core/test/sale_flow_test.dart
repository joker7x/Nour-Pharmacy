import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  late MemoryPharmacyStore store;
  late SaveSale saveSale;

  setUp(() {
    store = MemoryPharmacyStore(items: shelf, vendors: [farmakan]);
    saveSale = SaveSale(
      store: store,
      ids: SequentialIdGenerator(prefix: 'S'),
      clock: () => saleAt,
    );
  });

  SaleRequest theMockupSale({String? ticketId, Money? paid}) => SaleRequest(
        ticketId: ticketId,
        shiftId: saleShiftId,
        cashierName: cashier,
        at: saleAt,
        paidAmount: paid,
        lines: [
          SaleLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 2),
          SaleLineDraft(
              item: itemNamed('كتافلام 50 مجم'), packs: 1, discountBasisPoints: 1000),
          SaleLineDraft(item: itemNamed('فولتارين إيمولجيل'), packs: 1),
        ],
      );

  test('prices the mockup sale: 245.00 - 2.40 = 242.60', () async {
    final result = await saveSale(theMockupSale());

    expect(result.ticket.subtotal, Money.parse('245.00'));
    expect(result.ticket.discount, Money.parse('2.40'));
    expect(result.ticket.grandTotal, Money.parse('242.60'));
    expect(result.ticket.changeAmount, Money.zero);
    expect(result.ticket.date, '2026-12-17');
    expect(result.ticket.time, '14:05');
    expect(result.ticket.status, 'completed');
    expect(result.ticket.lines.first.lineTotal, Money.parse('175.00'));
    expect(result.ticket.lines[1].lineTotal, Money.parse('21.60'));
    expect(result.ticket.lines[2].lineTotal, Money.parse('46.00'));
  });

  test('takes stock off the shelf, pack by pack', () async {
    await saveSale(theMockupSale());

    expect((await store.itemById(1))!.stockPacks, 10);
    expect((await store.itemById(2))!.stockPacks, 19);
    expect((await store.itemById(3))!.stockPacks, 7);
    expect((await store.itemById(4))!.stockPacks, 30);
    expect(await store.stockMovementCount(), 3);
  });

  test('sells loose strips without touching the pack count', () async {
    final result = await saveSale(SaleRequest(
      shiftId: saleShiftId,
      cashierName: cashier,
      at: saleAt,
      lines: [SaleLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 0, units: 3)],
    ));

    expect(result.ticket.grandTotal, Money.parse('26.25'));
    // A pack is broken to serve 3 loose strips: 120 - 3 = 117 strips.
    final item = await store.itemById(1);
    expect(item!.stockPacks, 11);
    expect(item.stockUnits, 7);
    expect(item.stripsOnHand, 117);
  });

  test('gives change on cash', () async {
    final result = await saveSale(theMockupSale(paid: Money.parse('250.00')));
    expect(result.ticket.changeAmount, Money.parse('7.40'));
  });

  test('sells past the shelf and the balance goes below zero', () async {
    // He is at the counter with a customer: an empty shelf does not stop the
    // sale, it only has to show what actually left.
    final result = await saveSale(SaleRequest(
      shiftId: saleShiftId,
      cashierName: cashier,
      at: saleAt,
      lines: [SaleLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 13)],
    ));
    expect(result.ticket.grandTotal, Money.parse('1137.50'));
    expect(await store.ticketCount(), 1);
    final item = await store.itemById(1);
    expect(item!.stripsOnHand, -10);
    expect(item.isBelowMin, isTrue);
  });

  test('refuses an item that is sold by the pack only', () async {
    expect(
      () => SaleLine.price(
        id: 'L',
        item: Item(
          id: 5,
          itemCode: '5',
          name: 'بخاخ',
          parts: 1,
          salesPrice: Money.parse('30.00'),
          costPrice: Money.parse('20.00'),
        ),
        packs: 0,
        units: 1,
      ),
      throwsArgumentError,
    );
  });

  test('refuses a cash amount below the total', () async {
    expect(
      () => saveSale(theMockupSale(paid: Money.parse('240.00'))),
      throwsArgumentError,
    );
  });

  test('writes the ticket to the sync outbox exactly as the desktop reads it',
      () async {
    await saveSale(theMockupSale());
    final outbox = await store.pendingOutbox();
    expect(outbox, hasLength(1));
    expect(outbox.single.entity, SyncEntity.ticket);
    final payload = outbox.single.payload;
    expect(payload, contains('"grandTotal":242.6'));
    expect(payload, contains('"discountAmount":2.4'));
    expect(payload, contains('"paymentMethod":"cash"'));
  });

  test('numbers the tickets of a day in order', () async {
    await saveSale(theMockupSale());
    final second = await saveSale(theMockupSale());
    expect(second.ticket.ticketNumber, '2');
  });
}
