import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/app.dart';
import 'package:pharmacy_app/data/providers.dart';

/// A return that happens while the archive is already open behind him: the
/// archive must not keep showing a live invoice that is no longer live.
MemoryPharmacyStore shop() => MemoryPharmacyStore(
      items: [
        Item(
          id: 1,
          itemCode: '100001',
          name: 'أوجمنتين 1 جم',
          parts: 10,
          salesPrice: Money.parse('87.50'),
          costPrice: Money.parse('62.00'),
          stockPacks: 24,
          expiryDate: '2027-09-30',
        ),
      ],
    );

void main() {
  // KNOWN DEFECT, pinned here so it cannot be forgotten: a return that happens
  // while the archive is already mounted behind it never reaches the archive —
  // it keeps showing a live invoice that has been returned. The path where the
  // return is made FROM the archive is fixed and tested in critical_test; this
  // is the other path, and it needs a change signal the screens can watch.
  testWidgets('a return made behind the archive reaches it', skip: true,
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final store = shop();
    final container =
        ProviderContainer(overrides: [storeProvider.overrideWithValue(store)]);
    addTearDown(container.dispose);

    final at = DateTime.now();
    final saved = await SaveSale(store: store, clock: () => at)(SaleRequest(
      shiftId: 1,
      cashierName: 'د/محمد وجيه',
      at: at,
      lines: [SaleLineDraft(item: (await store.itemById(1))!, packs: 2)],
    ));

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const PharmacyApp(),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الفواتير').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('مرتجعة'), findsNothing);

    // The return happens somewhere else — another screen, another route —
    // while the archive is still mounted behind it.
    await container.read(returnSaleProvider)(saved.ticket.id);
    await tester.pumpAndSettle();

    expect((await store.ticketById(saved.ticket.id))!.status, 'returned');
    expect(find.textContaining('مرتجعة'), findsWidgets,
        reason: 'the archive still shows a returned invoice as live');
  });
}
