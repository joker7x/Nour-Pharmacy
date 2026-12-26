import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_engine.dart';
import 'package:pharmacy_app/data/sync/sync_providers.dart';
import 'package:pharmacy_app/features/more/sync_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// «ارفع كل الداتا دلوقتي» appears only when the two sides differ, runs the
/// bulk in pages, and disappears when they match.
class _Client extends SyncClient {
  _Client(this.state);
  final _State state;

  @override
  Future<Map<String, dynamic>> summary(String token) async => {
        'ok': true,
        'tickets': state.serverTickets,
        'cashTotal': 0.0,
        'entities': [
          {'entity': 'item', 'n': 1},
          {'entity': 'purchase', 'n': 0},
        ],
      };

  @override
  Future<({List<String> accepted, List<String> duplicates})> push(
      String token, List<Map<String, dynamic>> ops) async {
    final ids = [for (final op in ops) '${op['id']}'];
    state.serverTickets +=
        ids.where((id) => id.startsWith('hist:ticket:')).length;
    return (accepted: ids, duplicates: const <String>[]);
  }
}

class _State {
  _State(this.serverTickets);
  int serverTickets;
}

void main() {
  testWidgets('the button uploads and then disappears', (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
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
    for (var i = 1; i <= 40; i++) {
      await store.insertTicketIfAbsent(PosTicket(
        id: 't$i',
        ticketNumber: '$i',
        type: 'cash',
        date: '2026-12-26',
        time: '10:00',
        createdAt: '2026-12-26',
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
    final state = _State(0);
    final container = ProviderContainer(overrides: [
      storeProvider.overrideWithValue(store),
      syncClientProvider.overrideWithValue(_Client(state)),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: buildTheme(kPalette),
        home: const Directionality(
            textDirection: TextDirection.rtl, child: SyncScreen()),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('ارفع كل الداتا دلوقتي'), findsOneWidget);

    await tester.tap(find.text('ارفع كل الداتا دلوقتي'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(state.serverTickets, 40, reason: 'the bulk sent every ticket');
    expect(find.text('ارفع كل الداتا دلوقتي'), findsNothing,
        reason: 'nothing stays inviting him to upload what is already there');
  });
}
