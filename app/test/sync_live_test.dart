import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';

/// A real request from the app's own client to the shop's own server, on his
/// Cloudflare account. Not a curl: this is the code that will run on the phone.
void main() {
  const code = String.fromEnvironment('SHOP_CODE', defaultValue: '1234');
  final client = SyncClient();

  test('the shop server answers the app and takes an op once', () async {
    final health = await client.health();
    print('SYNC health=$health');
    expect(health['ok'], isTrue);

    // The shop claims the code on its first phone; a re-run is fine.
    try {
      await client.claim(code);
      print('SYNC claimed');
    } on SyncException catch (e) {
      print('SYNC claim => ${e.status} (already claimed)');
    }

    final device = await client.enroll(
      code: code,
      deviceId: 'probe-${DateTime.now().millisecondsSinceEpoch}',
      name: 'probe',
    );
    print('SYNC enrolled device=${device.deviceId} token=${device.token.length} chars');

    final opId = 'probe:item:1:1';
    final first = await client.push(device.token, [
      {
        'id': opId,
        'entity': 'item',
        'entityId': '1',
        'action': 'upsert',
        'rev': 1,
        'payload': {'id': 1, 'name': 'أوجمنتين', 'salesPrice': 87.5},
        'at': DateTime.now().toIso8601String(),
      }
    ]);
    print('SYNC first push accepted=${first.accepted} duplicates=${first.duplicates}');
    expect(first.accepted, [opId]);

    final again = await client.push(device.token, [
      {
        'id': opId,
        'entity': 'item',
        'entityId': '1',
        'action': 'upsert',
        'rev': 1,
        'payload': {'id': 1, 'name': 'أوجمنتين', 'salesPrice': 87.5},
        'at': DateTime.now().toIso8601String(),
      }
    ]);
    print('SYNC second push accepted=${again.accepted} duplicates=${again.duplicates}');
    expect(again.duplicates, [opId], reason: 'the same op is never counted twice');

    final summary = await client.summary(device.token);
    print('SYNC summary=$summary');
    expect(summary['ok'], isTrue);

    final catalog = await client.catalog(device.token);
    print('SYNC catalog version=${catalog.version} items=${catalog.count}');
    expect(catalog.count, greaterThan(0));

    final unauthorized = await client
        .push('nope', const [])
        .then((_) => 'no error')
        .catchError((Object e) => e.toString());
    print('SYNC bad token => $unauthorized');
    expect(unauthorized, contains('401'));
  }, timeout: const Timeout(Duration(seconds: 90)));
}
