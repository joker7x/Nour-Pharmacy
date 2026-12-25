import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_engine.dart';

/// Against the live worker, from the app's own HTTP client: the number and the
/// password create the shop, the same two open it again, and a token knows
/// which shop it belongs to.
void main() {
  test('a shop is a phone and a password, live', () async {
    final client = SyncClient();
    final store = MemoryPharmacyStore();
    final engine = SyncEngine(store, client);
    final phone = '0100000001${DateTime.now().second % 10}';

    final created = await engine.signUp(phone, 'Nour-2026-a');
    expect(created.phone, phone);
    expect(await store.syncValue(SyncEngine.shopIdKey), created.shopId);
    expect(await store.syncValue(SyncEngine.fullPushKey), '1');

    final me = await client.me(await engine.token() ?? '');
    expect((me['shop'] as Map)['phone'], phone);

    final second = await engine.signIn(phone, 'Nour-2026-a');
    expect(second.shopId, created.shopId);

    final other = await client.signIn(
        phone: phone,
        password: 'Nour-2026-a',
        deviceId: 'device-2',
        name: 'phone 2');
    await client.signOut(other.token);
    await expectLater(client.me(other.token), throwsA(isA<SyncException>()));
    expect((await client.me(await engine.token() ?? ''))['ok'], true);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
