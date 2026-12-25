import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_engine.dart';
import 'package:pharmacy_app/data/sync/sync_providers.dart';
import 'package:pharmacy_app/features/boot/login_screen.dart';

/// The one door into a shop: a number and a password, and no shop code.
class _Client extends SyncClient {
  _Client({this.fail = false});

  final bool fail;
  int signIns = 0;
  int signUps = 0;

  @override
  Future<({String shopId, String phone, String deviceId, String token})>
      signIn({
    required String phone,
    required String password,
    required String deviceId,
    required String name,
  }) async {
    signIns++;
    if (fail) throw SyncException('bad_login', 403);
    return (
      shopId: 'shop-1',
      phone: phone,
      deviceId: deviceId,
      token: 'tok-1'
    );
  }

  @override
  Future<({String shopId, String phone, String deviceId, String token})>
      signUp({
    required String phone,
    required String password,
    required String deviceId,
    required String name,
  }) async {
    signUps++;
    if (fail) throw SyncException('phone_taken', 409);
    return (
      shopId: 'shop-1',
      phone: phone,
      deviceId: deviceId,
      token: 'tok-1'
    );
  }
}

Future<({ProviderContainer container, _Client client, List<String> done})> open(
    WidgetTester tester,
    {bool fail = false, bool localData = false}) async {
  tester.view.physicalSize = const Size(392 * 2, 850 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final store = MemoryPharmacyStore();
  final client = _Client(fail: fail);
  final done = <String>[];
  final container = ProviderContainer(overrides: [
    storeProvider.overrideWithValue(store),
    syncClientProvider.overrideWithValue(client),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: LoginScreen(
        onDone: () => done.add('done'), hasLocalData: localData),
  ));
  await tester.pumpAndSettle();
  return (container: container, client: client, done: done);
}

void main() {
  testWidgets('the number and the password open the shop', (tester) async {
    final opened = await open(tester);

    await tester.enterText(find.byType(TextField).first, '01000000009');
    await tester.enterText(find.byType(TextField).last, 'Nour-2026-a');
    await tester.tap(find.text('ادخل'));
    await tester.pumpAndSettle();

    expect(opened.client.signIns, 1);
    expect(opened.done, hasLength(1));
    final store = opened.container.read(storeProvider);
    expect(await store.syncValue(SyncEngine.tokenKey), 'tok-1');
    expect(await store.syncValue(SyncEngine.shopIdKey), 'shop-1');
  });

  testWidgets('a new shop is created by the same two things', (tester) async {
    final opened = await open(tester, localData: true);
    expect(find.text('أنشئ صيدليتي بالداتا اللي على الموبايل'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '01000000009');
    await tester.enterText(find.byType(TextField).last, 'Nour-2026-a');
    await tester.tap(find.text('أنشئ صيدليتي بالداتا اللي على الموبايل'));
    await tester.pumpAndSettle();

    expect(opened.client.signUps, 1);
    final store = opened.container.read(storeProvider);
    expect(await store.syncValue(SyncEngine.fullPushKey), '1');
  });

  testWidgets('a wrong password says so in his words', (tester) async {
    final opened = await open(tester, fail: true);

    await tester.enterText(find.byType(TextField).first, '01000000009');
    await tester.enterText(find.byType(TextField).last, 'nope');
    await tester.tap(find.text('ادخل'));
    await tester.pumpAndSettle();

    expect(find.text('الرقم أو كلمة السر مش مظبوطين'), findsOneWidget);
    expect(opened.done, isEmpty);
  });
}
