import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_engine.dart';
import 'package:pharmacy_app/widgets/common.dart' show todayKey;

/// The proof he is afraid of: a phone with a shop's history goes up, then a
/// phone with nothing signs in with the same two things and the same totals
/// come back.
void main() {
  test('a wiped phone gets the shop back, to the piaster', () async {
    final client = SyncClient();
    final phone = '0100000003${DateTime.now().second % 10}';
    final day = todayKey(DateTime.now());

    final original = MemoryPharmacyStore();
    final item = Item(
      id: 1,
      itemCode: '6224000000001',
      name: 'أوجمنتين 1 جم',
      parts: 10,
      salesPrice: Money.parse('87.50'),
      costPrice: Money.parse('62.00'),
      stockPacks: 24,
      expiryDate: '2027-09-30',
    );
    await original.insertItems([item]);
    var total = Money.zero;
    for (var i = 1; i <= 25; i++) {
      final ticket = PosTicket(
        id: 't$i',
        ticketNumber: '$i',
        type: 'cash',
        date: day,
        time: '10:00',
        createdAt: day,
        shiftId: 1,
        cashierName: 'محمد',
        lines: [SaleLine.price(id: 'l$i', item: item, packs: 1)],
        subtotal: Money.parse('87.50'),
        discount: Money.zero,
        grandTotal: Money.parse('87.50'),
        paidAmount: Money.parse('87.50'),
        changeAmount: Money.zero,
        paymentMethod: 'cash',
        status: 'completed',
      );
      await original.insertTicketIfAbsent(ticket);
      total = total + ticket.grandTotal;
    }
    final before = await original.importTotals();
    expect(before.tickets, 25);
    expect(before.salesCashTotal, total);

    final engine = SyncEngine(original, client);
    await engine.signUp(phone, 'Nour-2026-a');
    final pushed = await engine.pushHistory();
    expect(pushed.error, isNull);

    final wiped = MemoryPharmacyStore();
    final fresh = SyncEngine(wiped, client);
    await fresh.signIn(phone, 'Nour-2026-a');
    final pulled = await fresh.pullHistory();
    expect(pulled.items, 1);
    expect(pulled.tickets, 25);

    final after = await wiped.importTotals();
    expect(after.tickets, before.tickets);
    expect(after.salesCashTotal, before.salesCashTotal);
    expect(after.salesCashTotal, total);

    final tickets = await wiped.ticketsForDate(day);
    expect(tickets, hasLength(25));
    expect(tickets.first.lines.first.name, 'أوجمنتين 1 جم');
    expect(tickets.first.grandTotal, Money.parse('87.50'));
  }, timeout: const Timeout(Duration(minutes: 2)));
}
