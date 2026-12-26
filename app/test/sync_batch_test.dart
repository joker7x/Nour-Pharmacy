import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_engine.dart';

/// The first sync must not be thousands of round trips, and it must let the
/// screen paint between them.
void main() {
  test('a shelf of 350 items goes up in four requests, not fourteen', () async {
    final store = MemoryPharmacyStore(items: [
      for (var i = 1; i <= 350; i++)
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
    var biggest = 0;
    final client = SyncClient(
      baseUrl: 'https://example.invalid',
      client: MockClient((request) async {
        requests++;
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final ops = (body['ops'] as List).length;
        if (ops > biggest) biggest = ops;
        // A real round trip takes time; the loop has to yield in between.
        await Future<void>.delayed(const Duration(milliseconds: 5));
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

    // The longest the event loop went without a turn: a frame cannot paint in
    // a gap longer than a frame.
    var last = DateTime.now();
    var longestGap = Duration.zero;
    final ticker = Timer.periodic(const Duration(milliseconds: 1), (_) {
      final now = DateTime.now();
      final gap = now.difference(last);
      if (gap > longestGap) longestGap = gap;
      last = now;
    });

    await engine.pushHistory(maxOps: 100000);
    ticker.cancel();

    print(
        'REQUESTS $requests BIGGEST $biggest GAP ${longestGap.inMilliseconds}ms');
    expect(requests, lessThanOrEqualTo(6),
        reason: '350 items at 100 a request is four, plus the vendor page');
    expect(biggest, lessThanOrEqualTo(100));
    expect(longestGap.inMilliseconds, lessThan(250),
        reason: 'the loop has to turn between pages so a frame can paint');
  }, timeout: const Timeout(Duration(minutes: 2)));
}
