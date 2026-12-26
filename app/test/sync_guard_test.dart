import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_engine.dart';

/// He opens the sale screen mid-sync: the push stops where it is, and the next
/// launch carries on from there instead of starting over.
void main() {
  test('a page in progress stops when he starts an invoice, and resumes',
      () async {
    final store = MemoryPharmacyStore(items: [
      for (var i = 1; i <= 300; i++)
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
    var requests = 0;
    final client = SyncClient(
      baseUrl: 'https://example.invalid',
      client: MockClient((request) async {
        requests++;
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
    final engine = SyncEngine(store, client);

    // He opens the sale screen after the first page.
    var open = false;
    final report = await engine.pushHistory(
      maxOps: 100000,
      mayContinue: () {
        if (requests >= 1) open = true;
        return !open;
      },
    );
    print('STOPPED AFTER $requests requests, pushed ${report.pushed}');
    expect(requests, 1, reason: 'it stops at the page boundary, not mid-page');
    final cursor = int.tryParse(await store.syncValue('sync.hist.item') ?? '');
    expect(cursor, isNotNull);
    expect(cursor, greaterThan(0), reason: 'the cursor is kept for next time');

    // He leaves the sale screen: the next launch continues from the cursor.
    final before = requests;
    await engine.pushHistory(maxOps: 100000, mayContinue: () => true);
    print('RESUMED with ${requests - before} more requests');
    expect(requests, greaterThan(before));
    final done = int.tryParse(await store.syncValue('sync.hist.item') ?? '');
    expect(done, 300, reason: 'the whole shelf went up in the end');
  }, timeout: const Timeout(Duration(minutes: 2)));
}
