import 'dart:convert';
import 'dart:io';

import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

/// The real export, imported twice into a real store. The numbers here are his
/// own: if any of them moves by a piaster the test fails.
void main() {
  final file = File('/downloads/pharmafly-history-v1.json-18ec3090.gz');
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
}
