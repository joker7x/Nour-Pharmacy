import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/more/customer_history_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// A customer is a record, not an account: his tickets open from his own page,
/// and deleting him leaves those tickets where they are.
void main() {
  testWidgets('his page lists his tickets, and deleting him keeps them',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final store = MemoryPharmacyStore(items: [
      Item(
        id: 1,
        itemCode: '100001',
        name: 'أوجمنتين 1 جم',
        parts: 10,
        salesPrice: Money.parse('87.50'),
        costPrice: Money.parse('62.00'),
        stockPacks: 10,
        expiryDate: '2027-09-30',
      ),
    ]);
    const customer = Customer(id: 1, name: 'أحمد علي', phone: '01000000000');
    await store.upsertCustomer(customer);
    final at = DateTime.now();
    await SaveSale(store: store, clock: () => at)(SaleRequest(
      shiftId: 1,
      cashierName: 'د/محمد وجيه',
      at: at,
      customerName: customer.name,
      lines: [SaleLineDraft(item: (await store.itemById(1))!, packs: 1)],
    ));

    final container = ProviderContainer(
        overrides: [storeProvider.overrideWithValue(store)]);
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: buildTheme(kPalette),
        home: const CustomerHistoryScreen(customer: customer),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('أحمد علي'), findsWidgets);
    expect(find.textContaining('فاتورة رقم'), findsOneWidget);
    expect(find.text('87.50'), findsWidgets);

    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('احذف'));
    await tester.pumpAndSettle();

    expect(await store.customerById(1), isNull);
    // The ticket he paid for is still in the archive.
    final all = await store.ticketsBetween('2000-01-01', '2100-01-01');
    expect(all, hasLength(1));
  });
}
