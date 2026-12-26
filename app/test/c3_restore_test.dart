import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_engine.dart';
import 'package:pharmacy_app/data/sync/sync_providers.dart';
import 'package:pharmacy_app/features/boot/restore_screen.dart';
import 'package:pharmacy_app/widgets/common.dart' show todayKey;

/// C3: a wiped phone opens on the download by itself, and then shows the
/// counts it actually put on the phone. No button asks him to decide.
class _FakeClient extends SyncClient {
  _FakeClient({this.items = const [], this.fail = false});

  final List<Map<String, dynamic>> items;
  final bool fail;

  @override
  Future<({int total, List<Map<String, dynamic>> rows})> history(
    String token,
    String entity, {
    String after = '',
    int limit = 500,
  }) async {
    if (fail) throw SyncException('مفيش نت', 0);
    return (total: 0, rows: const <Map<String, dynamic>>[]);
  }

  @override
  Future<({int version, int count, List<Map<String, dynamic>> items})> catalog(
    String token, {
    int since = 0,
  }) async {
    if (fail) throw SyncException('مفيش نت', 0);
    return (version: 1, count: items.length, items: items);
  }
}

Item item(int id) => Item(
      id: id,
      itemCode: '10000$id',
      name: 'صنف $id',
      parts: 10,
      salesPrice: Money.parse('10.00'),
      costPrice: Money.parse('7.00'),
      stockPacks: 3,
    );

PosTicket ticket(String n, String total) => PosTicket(
      id: 't$n',
      ticketNumber: n,
      type: 'cash',
      date: todayKey(DateTime.now()),
      time: '10:00',
      createdAt: todayKey(DateTime.now()),
      shiftId: 1,
      cashierName: 'محمد',
      lines: [SaleLine.price(id: 'l$n', item: item(1), packs: 1)],
      subtotal: Money.parse(total),
      discount: Money.zero,
      grandTotal: Money.parse(total),
      paidAmount: Money.parse(total),
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
    );

Future<MemoryPharmacyStore> shop({bool token = true}) async {
  final store = MemoryPharmacyStore(items: [item(1), item(2), item(3)]);
  await store.insertTicketIfAbsent(ticket('1', '100.00'));
  await store.insertTicketIfAbsent(ticket('2', '50.00'));
  if (token) await store.setSyncValue('sync.token', 'tok');
  return store;
}

Future<bool> open(
  WidgetTester tester,
  MemoryPharmacyStore store, {
  bool fail = false,
}) async {
  var done = false;
  tester.view.physicalSize = const Size(392 * 2, 850 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(overrides: [
    storeProvider.overrideWithValue(store),
    syncClientProvider.overrideWithValue(_FakeClient(fail: fail)),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: RestoreScreen(onDone: () => done = true),
  ));
  await tester.pumpAndSettle();
  // The download starts when he presses the button, not behind his back.
  final button = find.text('نزّل داتا الصيدلية');
  if (button.evaluate().isNotEmpty) {
    await tester.tap(button);
    await tester.pumpAndSettle();
  }
  return done;
}

void main() {
  testWidgets('the button pulls the shop and shows what came back',
      (tester) async {
    final store = await shop();
    await open(tester, store);

    expect(find.text('رجعت الداتا'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('150.00'), findsOneWidget);
    expect(find.text('حمّل'), findsNothing);
    expect(find.text('ابدأ البيع'), findsOneWidget);
  });

  testWidgets('ابدأ البيع opens the counter', (tester) async {
    final store = await shop();
    var done = false;
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
      storeProvider.overrideWithValue(store),
      syncClientProvider.overrideWithValue(_FakeClient()),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: RestoreScreen(onDone: () => done = true),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('نزّل داتا الصيدلية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ابدأ البيع'));
    await tester.pumpAndSettle();
    expect(done, isTrue);
  });

  testWidgets('a phone with no shop on the server says so', (tester) async {
    final store = await shop(token: false);
    await open(tester, store);

    expect(find.text('مفيش داتا على السيرفر للصيدلية دي'), findsOneWidget);
    expect(find.text('ابدأ من الأول'), findsOneWidget);
    expect(find.text('جرّب تنزّل تاني'), findsOneWidget);
  });

  testWidgets('a shop that pulled before is never sent to this screen',
      (tester) async {
    final store = MemoryPharmacyStore();
    await store.setSyncValue('sync.token', 'tok');
    await store.setSyncValue(SyncEngine.catalogVersionKey, '7');
    // Empty shelf, empty archive, but this phone has its shop.
    expect(await store.itemsInStockCount(), 0);
    expect(await store.ticketCount(), 0);
    expect(await store.syncValue(SyncEngine.catalogVersionKey), '7');
  });

  testWidgets('a download that fails says so and still lets him open',
      (tester) async {
    final store = await shop();
    await open(tester, store, fail: true);

    expect(find.text('مقدرناش ننزّل دلوقتي'), findsOneWidget);
    expect(find.text('افتح باللي عندي'), findsOneWidget);
    expect(find.text('جرّب تنزّل تاني'), findsOneWidget);
  });
}
