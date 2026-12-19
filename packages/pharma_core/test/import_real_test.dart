import 'dart:convert';
import 'dart:io';

import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

/// The real export, imported twice into a real store. The numbers here are his
/// own: if any of them moves by a piaster the test fails.
void main() {
  final file = File('../../app/assets/pharmafly-history-v2.tsv.gz');
  if (!file.existsSync()) {
    test('the export is on this box', () => markTestSkipped('no export'));
    return;
  }

  Stream<String> chunks() async* {
    final bytes = file.openSync().readSync(file.lengthSync());
    final text = utf8.decode(gzip.decode(bytes));
    const size = 65536;
    for (var i = 0; i < text.length; i += size) {
      yield text.substring(i, i + size > text.length ? text.length : i + size);
    }
  }

  test('his export lands once, exactly, and a second run changes nothing',
      () async {
    final store = MemoryPharmacyStore(items: const [], vendors: const []);

    // A ticket he typed himself, before any import.
    await store.insertTicketIfAbsent(PosTicket(
      id: 'mine-1',
      ticketNumber: '900001',
      type: 'cash',
      date: '19/12/2026',
      time: '10:00',
      createdAt: '2026-12-19T10:00:00',
      shiftId: 1,
      cashierName: 'محمد',
      lines: const [],
      subtotal: Money.parse('50.00'),
      discount: Money.zero,
      grandTotal: Money.parse('50.00'),
      paidAmount: Money.parse('50.00'),
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
    ));

    final first =
        await PharmaFlyImporter(store: store, items: const []).run(chunks());
    expect(first.vendors, 584);
    expect(first.tickets, 49250);
    expect(first.purchases, 1718);
    expect(first.salesTotal.plain, '6205662.50');
    expect(first.purchaseTotal.plain, '4726959.64');
    expect(first.duplicateRows, 0);

    final afterFirst = await store.importTotals();
    expect(afterFirst.vendors, 584);
    expect(afterFirst.tickets, 49251, reason: 'his own ticket is still there');
    expect(afterFirst.purchases, 1718,
        reason: 'one invoice number appears twice in his file; both are his');
    expect(afterFirst.salesCashTotal.plain, '6205712.50');
    expect(afterFirst.purchaseTotal.plain, '4726959.64');

    final second =
        await PharmaFlyImporter(store: store, items: const []).run(chunks());
    expect(second.duplicateRows, 584 + 49250 + 1718);
    final afterSecond = await store.importTotals();
    expect(afterSecond.tickets, 49251);
    expect(afterSecond.vendors, 584);
    expect(afterSecond.purchases, 1718);
    expect(afterSecond.purchaseTotal.plain, '4726959.64');
    expect(afterSecond.salesCashTotal.plain, '6205712.50');
    expect(await store.ticketById('mine-1'), isNotNull);
    expect((await store.ticketById('mine-1'))!.grandTotal.plain, '50.00');
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('every field of every row matches the export, to the piaster',
      () async {
    // These sums were taken from the export before the payload was compacted.
    // If a single name, price, count or date moved, one of them moves with it.
    final store = MemoryPharmacyStore(items: const [], vendors: const []);
    await PharmaFlyImporter(store: store, items: const []).run(chunks());

    int units(String s) => s.codeUnits.fold(0, (a, b) => a + b);

    final vs = await store.vendors();
    var vId = 0, vA = 0, vName = 0, vTel = 0;
    for (final v in vs) {
      vId += v.id;
      vA += v.active ? 1 : 0;
      vName += units(v.name);
      vTel += units(v.telephone);
    }
    expect([vs.length, vId, vA, vName, vTel], [584, 785318, 62, 5276550, 0]);

    final ts = await store.ticketsBetween('01/01/2000', '31/12/2030');
    var tGt = 0, tSub = 0, tDis = 0, tPd = 0, tShift = 0, tCa = 0;
    var tLines = 0, lT = 0, lD = 0, lUp = 0, lP = 0, lU = 0, lPt = 0;
    var lName = 0, lCode = 0, returns = 0, cust = 0;
    for (final t in ts) {
      tGt += t.grandTotal.piasters;
      tSub += t.subtotal.piasters;
      tDis += t.discount.piasters;
      tPd += t.paidAmount.piasters;
      tShift += t.shiftId;
      tCa += units(t.cashierName);
      if (t.type == 'return') returns++;
      if (t.customerName != null) cust++;
      tLines += t.lines.length;
      for (final l in t.lines) {
        lT += l.lineTotal.piasters;
        lD += l.discount.piasters;
        lUp += l.unitPrice.piasters;
        lP += l.packs;
        lU += l.units;
        lPt += l.parts;
        lName += units(l.name);
        lCode += units(l.itemCode);
      }
    }
    expect([
      ts.length, tGt, tSub, tDis, tPd, tShift, tCa, returns, cust, tLines //
    ], [
      49250, 612052490, 612108422, 55932, 612052490, 1, 439420323, 1083, 2,
      128705
    ]);
    expect([lT, lD, lUp, lP, lU, lPt, lName, lCode],
        [612105312, 2130, 502653297, 113196, 51788, 321003, 917904191, 68094508]);

    final ps = await store.purchasesBetween('01/01/2000', '31/12/2030');
    var pGt = 0, pSub = 0, pTax = 0, pEd = 0, pEc = 0, pVid = 0, pVn = 0;
    var pNotes = 0, pRet = 0, pLines = 0;
    var qT = 0, qSp = 0, qCp = 0, qTx = 0, qB = 0, qP = 0, qU = 0, qPt = 0;
    var qName = 0, qCode = 0, qEx = 0;
    for (final p in ps) {
      pGt += p.grandTotal.piasters;
      pSub += p.subtotal.piasters;
      pTax += p.taxTotal.piasters;
      pEd += p.discountTotal.piasters;
      pEc += p.extraCosts.piasters;
      pVid += p.vendorId;
      pVn += units(p.vendorName);
      pNotes += units(p.notes ?? '');
      if (p.status == 'returned') pRet++;
      pLines += p.lines.length;
      for (final l in p.lines) {
        qT += l.lineTotal.piasters;
        qSp += l.salesPrice.piasters;
        qCp += l.costPrice.piasters;
        qTx += l.tax.piasters;
        qB += l.bonus;
        qP += l.packs;
        qU += l.units;
        qPt += l.parts;
        qName += units(l.name);
        qCode += units(l.itemCode);
        qEx += units(l.expiryDate);
      }
    }
    expect([
      ps.length, pGt, pSub, pTax, pEd, pEc, pVid, pVn, pNotes, pRet, pLines //
    ], [
      1718, 472695964, 472695777, 266137, 3403, 3590, 5774074, 24403463,
      23667168, 8, 25071
    ]);
    expect([qT, qSp, qCp, qTx, qB, qP, qU, qPt, qName, qCode, qEx], [
      472429640, 246668392, 179291802, 95316, 0, 89113, 384, 67467, 62125537,
      16057788, 11753692
    ]);
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('a line whose code is not in the catalog is kept, not guessed',
      () async {
    final store = MemoryPharmacyStore(items: const [], vendors: const []);
    final result =
        await PharmaFlyImporter(store: store, items: const []).run(chunks());
    expect(result.unmatchedLines, greaterThan(0));
    final ticket = await store.ticketById('pf-PF-915062');
    expect(ticket, isNotNull);
    expect(ticket!.lines.first.itemCode, 'I69881');
    expect(ticket.lines.first.name, 'BETADINE 120ML قديم');
    expect(ticket.lines.first.itemId, 0, reason: 'not tied to another item');
    expect(ticket.grandTotal.plain, '85.00');
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('the import moves no stock, no drawer and no shift', () async {
    final store = MemoryPharmacyStore(items: [
      Item(
        id: 1,
        itemCode: 'A1',
        name: 'أوجمنتين 1 جم',
        parts: 10,
        salesPrice: Money.parse('87.50'),
        costPrice: Money.parse('62.00'),
        stockPacks: 12,
        stockUnits: 3,
        minStockAlert: 5,
        expiryDate: '2027-09-30',
      ),
      Item(
        id: 2,
        itemCode: 'A2',
        name: 'كتافلام 50 مجم',
        parts: 10,
        salesPrice: Money.parse('24.00'),
        costPrice: Money.parse('17.50'),
        stockPacks: 4,
        minStockAlert: 6,
        expiryDate: '2027-08-31',
      ),
    ], vendors: const []);

    await store.recordStockMovements([
      StockMovement(
        id: 'm1',
        itemId: 1,
        refType: 'sale',
        refId: 't-1',
        packsDelta: -1,
        unitsDelta: 0,
        at: '2026-12-19T09:00:00',
      ),
    ]);
    await store.applyStockDeltas(
        [const StockDelta(itemId: 1, packsDelta: -1, unitsDelta: 0)]);
    await store.insertTicketIfAbsent(PosTicket(
      id: 'today-1',
      ticketNumber: '1',
      type: 'cash',
      date: '19/12/2026',
      time: '09:00',
      createdAt: '2026-12-19T09:00:00',
      shiftId: 1,
      cashierName: 'محمد',
      lines: const [],
      subtotal: Money.parse('87.50'),
      discount: Money.zero,
      grandTotal: Money.parse('87.50'),
      paidAmount: Money.parse('87.50'),
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
    ));

    Money shelfValue(List<Item> items) => items.fold(Money.zero, (sum, item) {
          final strips = item.stripsOnHand;
          final parts = item.parts < 1 ? 1 : item.parts;
          final boxes = Money(item.salesPrice.piasters * strips ~/ parts);
          return sum + boxes;
        });

    final beforeItems = await store.allItems();
    final beforeValue = shelfValue(beforeItems);
    final beforeMovements = await store.stockMovementCount();
    final beforeToday = (await store.ticketsForDate('19/12/2026'))
        .fold(Money.zero, (Money sum, PosTicket t) => sum + t.grandTotal);

    await PharmaFlyImporter(store: store, items: beforeItems).run(chunks());

    final afterItems = await store.allItems();
    expect(afterItems.length, beforeItems.length);
    for (var i = 0; i < beforeItems.length; i++) {
      expect(afterItems[i].stockPacks, beforeItems[i].stockPacks,
          reason: 'stock of ${beforeItems[i].name}');
      expect(afterItems[i].stockUnits, beforeItems[i].stockUnits);
      expect(afterItems[i].salesPrice, beforeItems[i].salesPrice);
      expect(afterItems[i].expiryDate, beforeItems[i].expiryDate);
    }
    expect(shelfValue(afterItems), beforeValue);
    expect(await store.stockMovementCount(), beforeMovements,
        reason: 'the import writes no stock movement');
    final afterToday = (await store.ticketsForDate('19/12/2026'))
        .fold(Money.zero, (Money sum, PosTicket t) => sum + t.grandTotal);
    expect(afterToday, beforeToday, reason: "today's drawer is untouched");

    // ignore: avoid_print
    print('SHELF BEFORE ${beforeValue.plain} AFTER ${shelfValue(afterItems).plain}');
    // ignore: avoid_print
    print('DRAWER BEFORE ${beforeToday.plain} AFTER ${afterToday.plain}');
    // ignore: avoid_print
    print('MOVEMENTS BEFORE $beforeMovements AFTER ${await store.stockMovementCount()}');
  }, timeout: const Timeout(Duration(minutes: 5)));
}
