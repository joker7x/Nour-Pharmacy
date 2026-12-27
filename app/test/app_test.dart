import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/app.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/sale/sale_controller.dart';

MemoryPharmacyStore freshStore() => MemoryPharmacyStore(
      items: [
        Item(
          id: 1,
          itemCode: '100001',
          name: 'أوجمنتين 1 جم',
          parts: 10,
          salesPrice: Money.parse('87.50'),
          costPrice: Money.parse('62.00'),
          stockPacks: 12,
          expiryDate: '2027-09-30',
        ),
        Item(
          id: 2,
          itemCode: '100002',
          name: 'كتافلام 50 مجم',
          parts: 10,
          salesPrice: Money.parse('24.00'),
          costPrice: Money.parse('17.40'),
          stockPacks: 20,
          expiryDate: '2027-03-31',
        ),
        Item(
          id: 3,
          itemCode: '100003',
          name: 'فولتارين إيمولجيل',
          parts: 10,
          salesPrice: Money.parse('46.00'),
          costPrice: Money.parse('34.00'),
          stockPacks: 8,
          expiryDate: '2027-02-28',
        ),
      ],
      vendors: [
        const Vendor(id: 1, name: 'مكتب فارماكان', minimumOrder: Money(150000)),
      ],
    );

void main() {
  testWidgets('home renders the day summary, the today block and the bar',
      (tester) async {
    final store = freshStore();
    await tester.pumpWidget(ProviderScope(
      overrides: [storeProvider.overrideWithValue(store)],
      child: const PharmacyApp(),
    ));
    await tester.pumpAndSettle();

    // The unit is written once, on this label, and the figure under it is bare.
    expect(find.text('صافي مبيعات اليوم · ج.م'), findsOneWidget);
    expect(find.text('بيع جديد'), findsOneWidget);
    // A fresh shop has no tickets, and the today block says so in its own
    // words rather than printing an empty heading.
    expect(find.text('مفيش فواتير النهاردة'), findsOneWidget);
    expect(find.text('نقطة البيع'), findsOneWidget);
  });

  test('the sale controller prices the cart and saves it once', () async {
    final store = freshStore();
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    final controller = container.read(saleControllerProvider.notifier);
    final items = await store.allItems();
    controller.addItem(items[0], packs: 2);
    controller.addItem(items[1]);
    controller.addItem(items[2]);
    controller.setDiscount(1, 1000);

    final quote = container.read(saleControllerProvider).quote;
    expect(quote.subtotal, Money.parse('245.00'));
    expect(quote.discount, Money.parse('2.40'));
    expect(quote.grandTotal, Money.parse('242.60'));

    final ticket = await controller.save(shiftId: 1, cashier: 'محمد');
    expect(ticket, isNotNull);
    expect(ticket!.grandTotal, Money.parse('242.60'));
    expect(await store.ticketCount(), 1);
    expect(await store.stockMovementCount(), 3);
    expect((await store.itemById(1))!.stockPacks, 10);

    // The cart is empty after a save, so a second tap on pay does nothing.
    // (The same-id replay is covered against the store in pharma_core.)
    final second = await controller.save(shiftId: 1, cashier: 'محمد');
    expect(second, isNull);
    expect(await store.ticketCount(), 1);
  });
}
