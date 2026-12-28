import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_engine.dart';

/// One row that stayed behind must come back by itself.
///
/// The history walk resumes by offset over a list that changed under it: it
/// stepped over one row, saved an offset equal to the total, and never looked
/// at that row again. The server's own counts are the check that catches it -
/// a shortfall rewinds that entity's cursor so the next round walks it again.
void main() {
  test('a shortfall against the server rewinds the cursor and asks for a round',
      () async {
    final store = MemoryPharmacyStore(items: [
      for (var i = 1; i <= 5; i++)
        Item(
          id: i,
          itemCode: '1000$i',
          name: 'صنف $i',
          parts: 1,
          salesPrice: Money.parse('10.00'),
          costPrice: Money.parse('7.00'),
          stockPacks: 5,
        ),
    ]);
    await store.setSyncValue(SyncEngine.tokenKey, 'tok');
    // Every cursor says the walk finished, and the server is one item short.
    for (final key in ['sync.hist.item', 'sync.hist.ticket', 'sync.hist.purchase']) {
      await store.setSyncValue(key, '999');
    }
    final client = SyncClient(
      baseUrl: 'https://example.invalid',
      client: MockClient((request) async {
        if (request.url.path == '/v1/summary') {
          return http.Response(
              jsonEncode({
                'ok': true,
                'entities': [
                  {'entity': 'item', 'n': 4},
                  {'entity': 'vendor', 'n': 0},
                  {'entity': 'ticket', 'n': 0},
                  {'entity': 'purchase', 'n': 0},
                ],
              }),
              200);
        }
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
            jsonEncode({
              'ok': true,
              'accepted': [for (final op in body['ops'] as List) op['id']],
              'duplicates': [],
            }),
            200);
      }),
    );
    await SyncEngine(store, client).pushHistory();

    expect(await store.syncValue('sync.hist.item'), '0',
        reason: 'the item cursor is rewound so the missing row is walked again');
    expect(await store.syncValue(SyncEngine.fullPushKey), '1',
        reason: 'another round is asked for');
    final said = await store.syncValue('sync.push.error') ?? '';
    expect(said.contains('item 5/4'), isTrue, reason: 'the shortfall is named');
  });

  test('matching counts rewind nothing', () async {
    final store = MemoryPharmacyStore(items: [
      Item(
        id: 1,
        itemCode: '1',
        name: 'صنف',
        parts: 1,
        salesPrice: Money.parse('10.00'),
        costPrice: Money.parse('7.00'),
        stockPacks: 1,
      ),
    ]);
    await store.setSyncValue(SyncEngine.tokenKey, 'tok');
    await store.setSyncValue('sync.hist.item', '1');
    final client = SyncClient(
      baseUrl: 'https://example.invalid',
      client: MockClient((request) async {
        if (request.url.path == '/v1/summary') {
          return http.Response(
              jsonEncode({
                'ok': true,
                'entities': [
                  {'entity': 'item', 'n': 1},
                  {'entity': 'vendor', 'n': 0},
                  {'entity': 'ticket', 'n': 0},
                  {'entity': 'purchase', 'n': 0},
                ],
              }),
              200);
        }
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
            jsonEncode({
              'ok': true,
              'accepted': [for (final op in body['ops'] as List) op['id']],
              'duplicates': [],
            }),
            200);
      }),
    );
    await SyncEngine(store, client).pushHistory();
    expect(await store.syncValue('sync.hist.item'), '1');
    expect(await store.syncValue(SyncEngine.fullPushKey), isNot('1'));
  });
}
