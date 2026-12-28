import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/purchase/purchase_controller.dart';

/// The box on his shelf: سعر الجمهور 150.00, and what he paid for the last one
/// 100.50. A supplier invoice gives 30% off the public price, and that percent
/// may be taken off once - 105.00 - never twice (70.35).
Item ginco() => Item(
      id: 7490,
      itemCode: '6222012400072',
      name: 'GINCOSTAZEN 30CAP',
      parts: 3,
      salesPrice: Money.parse('150.00'),
      costPrice: Money.parse('100.50'),
      expiryDate: '2027-07-31',
    );

void main() {
  test('the invoice opens on the public price, not on the old cost', () {
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(MemoryPharmacyStore(items: [ginco()]))],
    );
    addTearDown(container.dispose);
    final controller = container.read(purchaseControllerProvider.notifier);
    controller.addItem(ginco());

    final line = container.read(purchaseControllerProvider).lines.single;
    expect(line.publicPrice, Money.parse('150.00'));
    expect(line.pharmacistPrice, Money.parse('150.00'));
  });

  test('30% off 150.00 is 105.00, once, everywhere', () {
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(MemoryPharmacyStore(items: [ginco()]))],
    );
    addTearDown(container.dispose);
    final controller = container.read(purchaseControllerProvider.notifier);
    controller.addItem(ginco());
    controller.update(0, (line) => line.copyWith(
        discount: LineDiscount(cents: 3000, isPercent: true)));

    final state = container.read(purchaseControllerProvider);
    final priced = state.priced.single;
    expect(priced.costPrice, Money.parse('150.00'));
    expect(priced.discountAmount, Money.parse('45.00'));
    expect(priced.lineTotal, Money.parse('105.00'));
    expect(state.total, Money.parse('105.00'));
    // What the row prints: the box price after the percent.
    expect(Money(priced.lineTotal.piasters ~/ 1), Money.parse('105.00'));
  });

  test('no discount is the public price, and a 30% off a 100.00 box is 70.00', () {
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(MemoryPharmacyStore(items: [ginco()]))],
    );
    addTearDown(container.dispose);
    final controller = container.read(purchaseControllerProvider.notifier);
    controller.addItem(ginco());
    expect(container.read(purchaseControllerProvider).priced.single.lineTotal,
        Money.parse('150.00'));

    controller.update(0, (line) => line.copyWith(publicPrice: Money.parse('100.00')));
    controller.update(0, (line) => line.copyWith(
        discount: LineDiscount(cents: 3000, isPercent: true)));
    expect(container.read(purchaseControllerProvider).priced.single.lineTotal,
        Money.parse('70.00'));
  });
}
