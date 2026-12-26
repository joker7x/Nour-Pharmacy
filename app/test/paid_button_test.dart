import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/sale/sale_controller.dart';
import 'package:pharmacy_app/features/sale/sale_screen.dart';

/// «المدفوع» is a small button and the phone's own keyboard. A sale completes
/// with it or without it, and the ticket records what he typed.
Item pill() => Item(
      id: 1,
      itemCode: '100001',
      name: 'أوجمنتين 1 جم',
      parts: 10,
      salesPrice: Money.parse('87.50'),
      costPrice: Money.parse('62.00'),
      stockPacks: 24,
      expiryDate: '2027-09-30',
    );

ProviderContainer container() {
  final store = MemoryPharmacyStore(items: [pill()]);
  final c =
      ProviderContainer(overrides: [storeProvider.overrideWithValue(store)]);
  addTearDown(c.dispose);
  return c;
}

Future<void> open(WidgetTester tester, ProviderContainer c) async {
  tester.view.physicalSize = const Size(392 * 2, 850 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: c,
    child: const MaterialApp(
      home:
          Directionality(textDirection: TextDirection.rtl, child: SaleScreen()),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the paid button opens a field, and the change shows',
      (tester) async {
    final c = container();
    await open(tester, c);
    c.read(saleControllerProvider.notifier).scan(pill());
    await tester.pumpAndSettle();

    await tester.tap(find.text('المدفوع'));
    await tester.pumpAndSettle();
    // The phone's own keyboard: a text field in the dialog, nothing of ours.
    final field = find.descendant(
        of: find.byType(AlertDialog), matching: find.byType(TextField));
    expect(field, findsOneWidget);
    await tester.enterText(field, '100');
    await tester.pumpAndSettle();
    expect(find.textContaining('91.25'), findsOneWidget);
    await tester.tap(find.text('تمام'));
    await tester.pumpAndSettle();
    expect(find.textContaining('المدفوع 100.00'), findsOneWidget);
  });

  testWidgets('a sale with no amount typed records the total as paid',
      (tester) async {
    final c = container();
    await open(tester, c);
    c.read(saleControllerProvider.notifier).scan(pill());
    await tester.pumpAndSettle();
    final saved = await c.read(saleControllerProvider.notifier).save(
          shiftId: 1,
          cashier: 'محمد',
          paid: c.read(saleControllerProvider).grandTotal,
        );
    expect(saved, isNotNull);
    // One strip of a ten-strip box at 87.50 is 8.75, and that is the total.
    expect(saved!.paidAmount, Money.parse('8.75'));
    expect(saved.changeAmount, Money.zero);
  });
}
