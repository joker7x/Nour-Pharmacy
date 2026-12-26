import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_engine.dart';

/// A download that dies mid-way continues from the last row it wrote, not
/// from the first one. This is the thing he found broken on his phone.
class _Pager extends SyncClient {
  _Pager({this.dropOnCall = -1, this.failFrom = 0});

  final int dropOnCall;
  final int failFrom;
  int calls = 0;
  final List<String> askedAfter = [];

  @override
  Future<({int total, List<Map<String, dynamic>> rows})> history(
    String token,
    String entity, {
    String after = '',
    int limit = 500,
  }) async {
    calls++;
    askedAfter.add('$entity:$after');
    if ((failFrom > 0 && calls >= failFrom) || calls == dropOnCall) {
      throw SyncException('النت قطع', 0);
    }
    const all = ['t1', 't2', 't3', 't4', 't5', 't6'];
    final from = after.isEmpty ? 0 : all.indexOf(after) + 1;
    final page = all.skip(from).take(2).toList();
    return (
      total: all.length,
      rows: [
        for (final id in page)
          {
            'id': id,
            'rev': 1,
            'payload': {
              'id': id,
              'ticketNumber': id.substring(1),
              'type': 'cash',
              'date': '2026-12-26',
              'time': '10:00',
              'createdAt': '2026-12-26',
              'shiftId': 1,
              'cashierName': 'محمد',
              'lines': const [],
              'subtotal': 0,
              'discount': 0,
              'grandTotal': 0,
              'paidAmount': 0,
              'changeAmount': 0,
              'paymentMethod': 'cash',
              'status': 'completed',
            },
          }
      ],
    );
  }

  @override
  Future<({int count, List<Map<String, dynamic>> items, int version})> catalog(
          String token,
          {int since = 0}) async =>
      (count: 0, items: const <Map<String, dynamic>>[], version: 1);
}

void main() {
  test('a dropped page is retried, and the cursor is written after each page',
      () async {
    final store = MemoryPharmacyStore();
    await store.setSyncValue(SyncEngine.tokenKey, 'tok');
    await store.setSyncValue(SyncEngine.shopIdKey, 'shop-1');
    final client = _Pager(dropOnCall: 2);
    final engine = SyncEngine(store, client);
    await engine.pullHistory(batch: 2);
    // The second call failed once and was retried, so the third real page was
    // asked for after t2 — never from the beginning again.
    expect(client.askedAfter, contains('ticket:t2'));
    expect(await store.ticketCount(), 6, reason: 'every ticket arrived');
    expect(await store.syncValue('sync.pull.ticket'), '',
        reason: 'a finished download clears its cursor');
  });

  test('a run that stops keeps its place and the next run continues', () async {
    final store = MemoryPharmacyStore();
    await store.setSyncValue(SyncEngine.tokenKey, 'tok');
    await store.setSyncValue(SyncEngine.shopIdKey, 'shop-1');
    // Every call fails: three tries, then the download stops with its cursor
    // wherever it got to.
    // Page one lands; every call after it fails, so the run stops there.
    final failing = _Pager(failFrom: 2);
    await expectLater(
        SyncEngine(store, failing).pullHistory(batch: 2), throwsA(anything));
    final cursor = await store.syncValue('sync.pull.ticket') ?? '';
    expect(cursor, 't2', reason: 'the first page was written and remembered');

    final second = _Pager();
    await SyncEngine(store, second).pullHistory(batch: 2);
    expect(second.askedAfter.first, 'ticket:t2',
        reason: 'the next run asks for what comes after t2, not from zero');
    expect(await store.ticketCount(), 6);
  });
}
