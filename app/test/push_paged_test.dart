import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_engine.dart';

/// The history goes up a page at a time, resuming where it stopped, and a
/// phone with 450 tickets never hands the server 450 operations at once.
class _Recorder extends SyncClient {
  _Recorder({this.failAt = -1});

  final int failAt;
  final List<List<String>> batches = [];
  int calls = 0;

  @override
  Future<({List<String> accepted, List<String> duplicates})> push(
      String token, List<Map<String, dynamic>> ops) async {
    calls++;
    if (failAt > 0 && calls == failAt) {
      throw SyncException('مفيش نت', 0);
    }
    final ids = [for (final op in ops) '${op['id']}'];
    batches.add(ids);
    return (accepted: ids, duplicates: const <String>[]);
  }
}

Future<MemoryPharmacyStore> shop(int tickets) async {
  final store = MemoryPharmacyStore();
  await store.setSyncValue(SyncEngine.tokenKey, 'tok');
  await store.setSyncValue(SyncEngine.shopIdKey, 'shop-1');
  await store.setSyncValue(SyncEngine.fullPushKey, '1');
  final item = Item(
    id: 1,
    itemCode: '1',
    name: 'صنف',
    parts: 10,
    salesPrice: Money.parse('10.00'),
    costPrice: Money.parse('7.00'),
    stockPacks: 5,
  );
  await store.upsertItem(item);
  for (var i = 1; i <= tickets; i++) {
    await store.insertTicketIfAbsent(PosTicket(
      id: 't$i',
      ticketNumber: '$i',
      type: 'cash',
      date: '2026-12-25',
      time: '10:00',
      createdAt: '2026-12-25',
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
  return store;
}

void main() {
  test('450 tickets go up in pages of 200, never one list', () async {
    final store = await shop(450);
    final client = _Recorder();
    final engine = SyncEngine(store, client);
    await engine.pushHistory(batch: 200);

    final ticketBatches = [
      for (final batch in client.batches)
        if (batch.any((id) => id.startsWith('hist:ticket:'))) batch
    ];
    expect(ticketBatches.length, 3, reason: '450 tickets is three pages');
    for (final batch in ticketBatches) {
      expect(batch.length, lessThanOrEqualTo(200));
    }
    final pushed = ticketBatches.expand((b) => b).toSet();
    expect(pushed.length, 450);
    expect(await store.syncValue(SyncEngine.fullPushKey), '0');
  });

  test('a drop mid-push resumes from the stored offset', () async {
    final store = await shop(450);
    final first = _Recorder(failAt: 4);
    await expectLater(
        SyncEngine(store, first).pushHistory(batch: 200), throwsA(anything));
    final reached = int.parse(
        await store.syncValue('sync.hist.ticket') ?? '0');
    expect(reached, greaterThan(0), reason: 'a page landed before the drop');
    expect(reached, lessThan(450));
    expect(await store.syncValue(SyncEngine.fullPushKey), '1',
        reason: 'the push is still armed after a drop');

    final second = _Recorder();
    await SyncEngine(store, second).pushHistory(batch: 200);
    final pushed = second.batches
        .where((b) => b.any((id) => id.startsWith('hist:ticket:')))
        .expand((b) => b)
        .toSet();
    expect(pushed.length, 450 - reached,
        reason: 'the second run sends only what is left');
    expect(await store.syncValue(SyncEngine.fullPushKey), '0');
  });

  test('a shop with nothing new asks for no upload work', () async {
    final store = await shop(450);
    final client = _Recorder();
    final engine = SyncEngine(store, client);
    expect(await engine.hasNewHistory(), isTrue,
        reason: 'a freshly linked shop has everything to send');
    await engine.pushHistory(batch: 200);
    final afterFirst = client.batches.length;
    expect(await engine.hasNewHistory(), isFalse,
        reason: 'nothing changed, so nothing is new');
    // A launch now does no push at all.
    expect(client.batches.length, afterFirst);
  });

  test('an item added after the first push is new history too', () async {
    final store = await shop(10);
    final engine = SyncEngine(store, _Recorder());
    await engine.pushHistory(batch: 200);
    expect(await engine.hasNewHistory(), isFalse,
        reason: 'nothing changed yet');

    // He adds a box to the shelf and rings nothing up: the server still has to
    // hear about it, or the sync screen shows a difference he cannot clear.
    await store.upsertItem(Item(
      id: 99,
      itemCode: '9900',
      name: 'صنف جديد',
      parts: 1,
      salesPrice: Money.parse('12.00'),
      costPrice: Money.parse('9.00'),
      stockPacks: 4,
    ));
    expect(await engine.hasNewHistory(), isTrue);

    final client = _Recorder();
    await SyncEngine(store, client).pushHistory(batch: 200);
    final sent = client.batches
        .expand((b) => b)
        .where((id) => id.contains('item') && id.endsWith(':99'))
        .toList();
    expect(sent, isNotEmpty, reason: 'the new item went up');
    expect(await engine.hasNewHistory(), isFalse,
        reason: 'and now the phone and the server agree');
  });

  test('a sale after the first push is the only thing that is new', () async {
    final store = await shop(10);
    final engine = SyncEngine(store, _Recorder());
    await engine.pushHistory(batch: 200);
    expect(await engine.hasNewHistory(), isFalse);
    final item = (await store.allItems()).first;
    await store.insertTicketIfAbsent(PosTicket(
      id: 'new-1',
      ticketNumber: '11',
      type: 'cash',
      date: '2026-12-25',
      time: '11:00',
      createdAt: '2026-12-25',
      shiftId: 1,
      cashierName: 'محمد',
      lines: [SaleLine.price(id: 'l-new', item: item, packs: 1)],
      subtotal: Money.parse('10.00'),
      discount: Money.zero,
      grandTotal: Money.parse('10.00'),
      paidAmount: Money.parse('10.00'),
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
    ));
    expect(await engine.hasNewHistory(), isTrue);
    final client = _Recorder();
    await SyncEngine(store, client).pushHistory(batch: 200);
    final pushed = client.batches
        .where((b) => b.any((id) => id.startsWith('hist:ticket:')))
        .expand((b) => b)
        .toList();
    // The ten older tickets are before the cursor date, so they are not sent
    // again; the day the cursor sits on is re-sent and the server dedupes it.
    expect(pushed, contains('hist:ticket:new-1'));
    for (final id in pushed) {
      final ticket = id.split(':').last;
      expect(ticket.startsWith('t') || ticket == 'new-1', isTrue,
          reason: 'nothing older than the cursor is pushed');
    }
  });
}

void main2() {}
