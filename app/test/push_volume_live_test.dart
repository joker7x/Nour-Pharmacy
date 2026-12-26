import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_engine.dart';
import 'package:pharmacy_app/widgets/common.dart' show todayKey;

/// The push, live: a shop that has been selling signs up, everything on the
/// phone goes up, and the server's own summary agrees with the phone's totals.
void main() {
  test('the shelf and the history go up, and the counts tie', () async {
    final client = SyncClient();
    final store = MemoryPharmacyStore();
    final engine = SyncEngine(store, client);
    final phone = '0100000009${DateTime.now().second % 10}';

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
    await store.insertItems([item]);
    var total = Money.zero;
    for (var i = 1; i <= 500; i++) {
      final ticket = PosTicket(
        id: 't$i',
        ticketNumber: '$i',
        type: 'cash',
        date: todayKey(DateTime.now()),
        time: '10:0${i % 10}',
        createdAt: todayKey(DateTime.now()),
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
      await store.insertTicketIfAbsent(ticket);
      total = total + ticket.grandTotal;
    }

    await engine.signUp(phone, 'Nour-2026-a');
    final watch = Stopwatch()..start();
    final report = await engine.pushHistory(
        onProgress: (what, done, total) => print('$what $done/$total'));
    print('push took ${watch.elapsedMilliseconds}ms, error=${report.error}');
    expect(report.error, isNull);
    expect(report.pushed, greaterThanOrEqualTo(501));

    final token = await engine.token() ?? '';
    final summary = await client.summary(token);
    expect(summary["tickets"], 500);
    expect(Money.parse('${summary['cashTotal']}'), total);

    final catalog = await client.catalog(token);
    expect(catalog.count, 1);
    expect((catalog.items.first['item'] as Map)['name'], 'أوجمنتين 1 جم');

    final again = await engine.pushHistory();
    expect(again.pushed, 0);
    expect(again.duplicates, greaterThanOrEqualTo(501));
    expect((await client.summary(token))['tickets'], 500);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
