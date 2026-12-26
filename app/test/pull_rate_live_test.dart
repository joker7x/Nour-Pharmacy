import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_engine.dart';

/// How fast a shop comes down through the real server, measured, not guessed.
void main() {
  test('the shop comes down at a measurable rate', () async {
    final client = SyncClient();
    final store = MemoryPharmacyStore();
    final engine = SyncEngine(store, client);
    final phone = '0100000003${DateTime.now().second % 10}';
    final item = Item(
      id: 1,
      itemCode: '1',
      name: 'صنف',
      parts: 10,
      salesPrice: Money.parse('10.00'),
      costPrice: Money.parse('7.00'),
      stockPacks: 5,
      expiryDate: '2027-09-30',
    );
    await store.insertItems([item]);
    for (var i = 1; i <= 1200; i++) {
      await store.insertTicketIfAbsent(PosTicket(
        id: 't$i',
        ticketNumber: '$i',
        type: 'cash',
        date: '2026-12-26',
        time: '10:00',
        createdAt: '2026-12-26',
        shiftId: 1,
        cashierName: 'محمد',
        lines: [SaleLine.price(id: 'l$i', item: item, packs: 1)],
        subtotal: Money.parse('10.00'),
        discount: Money.zero,
        grandTotal: Money.parse('10.00'),
        paidAmount: Money.parse('10.00'),
        changeAmount: Money.zero,
        paymentMethod: 'cash',
        status: 'completed',
      ));
    }
    await engine.signUp(phone, 'Nour-2026-a');
    final watch = Stopwatch()..start();
    await engine.pushHistory();
    final pushed = watch.elapsedMilliseconds;

    final fresh = MemoryPharmacyStore();
    await fresh.setSyncValue(SyncEngine.tokenKey, await engine.token() ?? '');
    await fresh.setSyncValue(SyncEngine.shopIdKey, 'shop');
    final pullWatch = Stopwatch()..start();
    final pulled = await SyncEngine(fresh, client).pullHistory(batch: 5000);
    final ms = pullWatch.elapsedMilliseconds;
    print('PUSH ${1201} ops in ${pushed}ms');
    print('PULL ${pulled.tickets} tickets in ${ms}ms '
        '(${(pulled.tickets * 1000 / ms).round()} a second)');
    expect(pulled.tickets, 1200);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
