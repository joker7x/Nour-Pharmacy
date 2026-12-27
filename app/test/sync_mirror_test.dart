import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_providers.dart';
import 'package:pharmacy_app/features/more/sync_screen.dart';
import 'package:pharmacy_app/widgets/common.dart' show todayKey;

/// المزامنة is a mirror: the phone's numbers and the server's, side by side,
/// and one plain line about the state. The server column is read live.
class _Client extends SyncClient {
  _Client({this.tickets = 3, this.fail = false});

  final int tickets;
  final bool fail;

  @override
  Future<Map<String, dynamic>> summary(String token) async {
    if (fail) throw SyncException('مفيش نت', 0);
    return {
      'ok': true,
      'tickets': tickets,
      'cashTotal': 300.0,
      'entities': [
        {'entity': 'item', 'n': 1},
        {'entity': 'purchase', 'n': 0},
      ],
    };
  }
}

Future<void> open(WidgetTester tester, MemoryPharmacyStore store,
    {_Client? client}) async {
  tester.view.physicalSize = const Size(392 * 2, 850 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(overrides: [
    storeProvider.overrideWithValue(store),
    syncClientProvider.overrideWithValue(client ?? _Client()),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: const MaterialApp(
      home: Directionality(
          textDirection: TextDirection.rtl, child: SyncScreen()),
    ),
  ));
  await tester.pumpAndSettle();
}

Future<MemoryPharmacyStore> shop({int tickets = 3, bool linked = true}) async {
  final item = Item(
    id: 1,
    itemCode: '1',
    name: 'صنف',
    parts: 10,
    salesPrice: Money.parse('100.00'),
    costPrice: Money.parse('70.00'),
    stockPacks: 5,
  );
  final store = MemoryPharmacyStore(items: [item]);
  for (var i = 1; i <= tickets; i++) {
    await store.insertTicketIfAbsent(PosTicket(
      id: 't$i',
      ticketNumber: '$i',
      type: 'cash',
      date: todayKey(DateTime.now()),
      time: '10:00',
      createdAt: todayKey(DateTime.now()),
      shiftId: 1,
      cashierName: 'محمد',
      lines: [SaleLine.price(id: 'l$i', item: item, packs: 1)],
      subtotal: Money.parse('100.00'),
      discount: Money.zero,
      grandTotal: Money.parse('100.00'),
      paidAmount: Money.parse('100.00'),
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
    ));
  }
  if (linked) await store.setSyncValue('sync.token', 'tok');
  return store;
}

void main() {
  testWidgets('the two columns match and the line says so', (tester) async {
    await open(tester, await shop(tickets: 3),
        client: _Client(tickets: 3));
    expect(find.text('على الموبايل'), findsOneWidget);
    expect(find.text('على السيرفر'), findsOneWidget);
    expect(find.text('كله مرفوع — الموبايل والسيرفر زي بعض.'), findsOneWidget);
  });

  testWidgets('a phone ahead of the server says how much is left',
      (tester) async {
    await open(tester, await shop(tickets: 5), client: _Client(tickets: 3));
    // Two takes the dual: «فاضل 2 فاتورتين».
    expect(find.text('فاضل 2 فاتورتين تطلع للسيرفر.'), findsOneWidget);
  });

  testWidgets('an unlinked phone says so instead of showing zeros',
      (tester) async {
    await open(tester, await shop(linked: false));
    expect(find.text('على السيرفر'), findsNothing);
    expect(find.textContaining('الموبايل مش مربوط بصيدلية على السيرفر'),
        findsOneWidget);
  });

  testWidgets('a server that cannot be reached says that, not zero',
      (tester) async {
    await open(tester, await shop(), client: _Client(fail: true));
    expect(find.textContaining('مش عارف يوصل للسيرفر'), findsOneWidget);
    expect(find.text('على السيرفر'), findsNothing);
  });
}
