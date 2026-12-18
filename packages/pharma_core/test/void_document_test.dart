import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

/// A saved ticket can be taken back, a saved invoice can be corrected or
/// voided, and a customer can be put on a sale after it was saved. What ties
/// all of it together: the stock and the day's money follow the paper.
void main() {
  late MemoryPharmacyStore store;
  late SaveSale saveSale;
  late SavePurchase savePurchase;

  setUp(() {
    store = MemoryPharmacyStore(items: shelf, vendors: [farmakan]);
    saveSale = SaveSale(store: store, clock: () => saleAt);
    savePurchase = SavePurchase(store: store, clock: () => saleAt);
  });

  Future<PosTicket> oneSale({int packs = 2}) async {
    final result = await saveSale(SaleRequest(
      shiftId: saleShiftId,
      cashierName: cashier,
      at: saleAt,
      lines: [SaleLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: packs)],
    ));
    return result.ticket;
  }

  test('voiding a sale puts the boxes back and keeps the ticket row', () async {
    final before = (await store.itemById(itemNamed('أوجمنتين 1 جم').id))!
        .stripsOnHand;
    final ticket = await oneSale();
    final afterSale = (await store.itemById(ticket.lines.first.itemId))!;

    final voided = await VoidSale(store: store, clock: () => saleAt)(ticket.id);

    expect(voided.status, 'voided');
    expect(voided.ticketNumber, ticket.ticketNumber);
    expect((await store.ticketById(ticket.id))!.status, 'voided');
    final after = (await store.itemById(ticket.lines.first.itemId))!;
    expect(after.stripsOnHand, before);
    expect(afterSale.stripsOnHand, lessThan(before));
  });

  test('a voided sale is out of the day money, the row is still there',
      () async {
    final kept = await oneSale();
    final gone = await oneSale();
    await VoidSale(store: store, clock: () => saleAt)(gone.id);

    final tickets = await store.ticketsForDate(kept.date);
    final totals = DayTotals.of(kept.date, tickets);

    expect(tickets.length, 2);
    expect(totals.ticketCount, 1);
    expect(totals.net, kept.grandTotal);
  });

  test('a return brings the goods back and the money out', () async {
    final before = (await store.itemById(itemNamed('أوجمنتين 1 جم').id))!
        .stripsOnHand;
    final ticket = await oneSale();

    final returned =
        await ReturnSale(store: store, clock: () => saleAt)(ticket.id);

    expect(returned.type, 'return');
    expect(returned.grandTotal, -ticket.grandTotal);
    expect((await store.itemById(ticket.lines.first.itemId))!.stripsOnHand,
        before);
    expect((await store.ticketById(ticket.id))!.status, 'returned');

    final totals =
        DayTotals.of(ticket.date, await store.ticketsForDate(ticket.date));
    expect(totals.returns, ticket.grandTotal);
    expect(totals.net, Money.zero);
  });

  test('a partial return leaves the ticket open for the rest', () async {
    final ticket = await saveSale(SaleRequest(
      shiftId: saleShiftId,
      cashierName: cashier,
      at: saleAt,
      lines: [
        SaleLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 2),
        SaleLineDraft(item: itemNamed('فولتارين إيمولجيل'), packs: 1),
      ],
    )).then((result) => result.ticket);

    final returned = await ReturnSale(store: store, clock: () => saleAt)(
        ticket.id,
        lineIndexes: [0]);

    expect(returned.lines.length, 1);
    expect((await store.ticketById(ticket.id))!.status, 'completed');
    expect(returned.grandTotal.piasters, lessThan(0));
  });

  test('voiding a supplier invoice takes back only what is still on the shelf',
      () async {
    final saved = await savePurchase(PurchaseRequest(
      vendor: farmakan,
      invoiceCode: '87774',
      at: saleAt,
      lines: [
        PurchaseLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 10),
      ],
    ));
    final invoice = saved.invoice;
    final received = (await store.itemById(invoice.lines.first.itemId))!
        .stripsOnHand;

    // Six of the ten boxes go out the door before he voids the invoice.
    await saveSale(SaleRequest(
      shiftId: saleShiftId,
      cashierName: cashier,
      at: saleAt,
      lines: [SaleLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 6)],
    ));

    final result =
        await VoidPurchase(store: store, clock: () => saleAt)(invoice.id);

    expect(result.invoice.status, 'voided');
    expect((await store.purchaseById(invoice.id))!.status, 'voided');
    expect((await store.itemById(invoice.lines.first.itemId))!.stripsOnHand,
        received - 6 * itemNamed('أوجمنتين 1 جم').parts - 10 * itemNamed('أوجمنتين 1 جم').parts);
    expect(result.result.isShort, isFalse);
  });

  test('a voided invoice never takes stock below zero', () async {
    final saved = await savePurchase(PurchaseRequest(
      vendor: farmakan,
      invoiceCode: '87701',
      at: saleAt,
      lines: [
        PurchaseLineDraft(item: itemNamed('سيتال 500 مجم'), packs: 4),
      ],
    ));
    final item = itemNamed('سيتال 500 مجم');

    // The whole shelf sells out, so there is nothing left to take back.
    await saveSale(SaleRequest(
      shiftId: saleShiftId,
      cashierName: cashier,
      at: saleAt,
      lines: [
        SaleLineDraft(
            item: item,
            packs: (await store.itemById(item.id))!.stockPacks,
            units: (await store.itemById(item.id))!.stockUnits)
      ],
    ));

    final result =
        await VoidPurchase(store: store, clock: () => saleAt)(saved.invoice.id);

    expect(result.result.isShort, isTrue);
    expect(result.result.shortfalls.first.name, item.name);
    expect((await store.itemById(item.id))!.stripsOnHand, 0);
  });

  test('editing a supplier invoice moves the stock with the new lines',
      () async {
    final saved = await savePurchase(PurchaseRequest(
      vendor: farmakan,
      invoiceCode: '87774',
      at: saleAt,
      lines: [
        PurchaseLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 10),
      ],
    ));
    final invoice = saved.invoice;
    final item = itemNamed('أوجمنتين 1 جم');
    final afterFirst = (await store.itemById(item.id))!.stripsOnHand;

    await savePurchase(PurchaseRequest(
      invoiceId: invoice.id,
      replace: true,
      vendor: farmakan,
      invoiceCode: '87774',
      at: saleAt,
      lines: [PurchaseLineDraft(item: item, packs: 4)],
    ));

    final afterEdit = (await store.itemById(item.id))!.stripsOnHand;
    expect(afterEdit, afterFirst - 6 * item.parts);
    expect((await store.purchaseById(invoice.id))!.lines.first.packs, 4);
    expect(await store.purchaseCount(), 1);
  });

  test('editing a sale keeps its number and moves the stock with the lines',
      () async {
    final item = itemNamed('أوجمنتين 1 جم');
    final ticket = await oneSale();
    final afterSale = (await store.itemById(item.id))!.stripsOnHand;

    final edited = await saveSale(SaleRequest(
      ticketId: ticket.id,
      replace: true,
      shiftId: saleShiftId,
      cashierName: cashier,
      at: saleAt,
      lines: [SaleLineDraft(item: item, packs: 1)],
    )).then((result) => result.ticket);

    expect(edited.ticketNumber, ticket.ticketNumber);
    expect(edited.lines.first.packs, 1);
    expect((await store.ticketById(ticket.id))!.lines.first.packs, 1);
    expect((await store.itemById(item.id))!.stripsOnHand,
        afterSale + item.parts);
    expect((await store.ticketsForDate(ticket.date)).length, 1);
  });

  test('a customer can be named on a ticket he already saved', () async {
    final ticket = await oneSale();

    final named = await NameTicketCustomer(store: store)(
      ticket.id,
      name: 'أم محمد',
      phone: '0100',
    );

    expect(named.customerName, 'أم محمد');
    expect((await store.ticketById(ticket.id))!.customerName, 'أم محمد');
  });
}
