import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/receipt/receipt_pdf.dart';
import 'package:pharmacy_app/features/sale/sale_controller.dart';
import 'package:pharmacy_app/features/sale/sale_screen.dart';

/// The four numbers that were wrong once and must never drift again: the count
/// he types into the cart, the number a ticket gets, the date and shift a
/// corrected ticket keeps, and the price a receipt line multiplies out to.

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

void main() {
  test('the typed count is what the line holds, not a step from it', () {
    final store = MemoryPharmacyStore(items: [pill()]);
    final c = ProviderContainer(overrides: [storeProvider.overrideWithValue(store)]);
    addTearDown(c.dispose);
    final controller = c.read(saleControllerProvider.notifier);
    controller.scan(pill());

    controller.setQuantity(0, 7);

    final line = c.read(saleControllerProvider).lines.first;
    expect(controller.quantityOf(line), 7);
    expect(line.units, 7);
    expect(line.packs, 0);
  });

  testWidgets('typing a count into the cart keeps the number', (tester) async {
    final store = MemoryPharmacyStore(items: [pill()]);
    final c = ProviderContainer(overrides: [storeProvider.overrideWithValue(store)]);
    addTearDown(c.dispose);
    c.read(saleControllerProvider.notifier).scan(pill());

    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: const MaterialApp(
        home: Directionality(
            textDirection: TextDirection.rtl, child: SaleScreen()),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('1').first);
    await tester.pumpAndSettle();
    expect(find.text('العدد'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '7');
    await tester.tap(find.text('تم'));
    await tester.pumpAndSettle();

    final line = c.read(saleControllerProvider).lines.first;
    expect(c.read(saleControllerProvider.notifier).quantityOf(line), 7);
    expect(find.text('7'), findsWidgets);
  });

  test('ticket numbers run on: no gap, no repeat', () async {
    final store = MemoryPharmacyStore(items: [pill()]);
    final at = DateTime(2026, 12, 18, 13, 12);
    final save = SaveSale(store: store, clock: () => at);

    final first = (await save(SaleRequest(
      shiftId: 1,
      cashierName: 'د/محمد وجيه',
      at: at,
      lines: [SaleLineDraft(item: pill(), packs: 1)],
    )))
        .ticket;
    final second = (await save(SaleRequest(
      shiftId: 1,
      cashierName: 'د/محمد وجيه',
      at: at,
      lines: [SaleLineDraft(item: pill(), packs: 1)],
    )))
        .ticket;

    expect(int.parse(second.ticketNumber),
        int.parse(first.ticketNumber) + 1);
    expect(await store.nextTicketNumber('2026-12-18'),
        int.parse(second.ticketNumber) + 1);
  });

  test('a corrected ticket keeps its date, its number and its shift', () async {
    final store = MemoryPharmacyStore(items: [pill()]);
    final at = DateTime(2026, 12, 18, 13, 12);
    final save = SaveSale(store: store, clock: () => at);
    final ticket = (await save(SaleRequest(
      shiftId: 3,
      cashierName: 'د/محمد وجيه',
      at: at,
      lines: [SaleLineDraft(item: pill(), packs: 1)],
    )))
        .ticket;

    // The correction is rung the next morning, on another shift.
    final nextMorning = DateTime(2026, 12, 19, 9, 5);
    final corrected = (await SaveSale(store: store, clock: () => nextMorning)(
      SaleRequest(
        shiftId: 4,
        cashierName: 'د/محمد وجيه',
        at: nextMorning,
        ticketId: ticket.id,
        replace: true,
        lines: [SaleLineDraft(item: pill(), packs: 2)],
      ),
    ))
        .ticket;

    expect(corrected.id, ticket.id);
    expect(corrected.ticketNumber, ticket.ticketNumber);
    expect(corrected.date, ticket.date);
    expect(corrected.time, ticket.time);
    expect(corrected.shiftId, 3);
    expect(corrected.lines.first.packs, 2);
  });

  test('a receipt line multiplies out to the money it charged', () {
    final item = pill();

    final boxes = SaleLine.price(id: 'a', item: item, packs: 2);
    expect(receiptLineText(boxes), '2 علبة × 87.50');
    expect(receiptUnitPrice(boxes).piasters * 2, boxes.lineTotal.piasters);

    final strips = SaleLine.price(id: 'b', item: item, packs: 0, units: 3);
    // The strip price is the box divided by what is in it: 87.50 / 10.
    expect(receiptLineText(strips), '3 شريط × 8.75');
    expect(receiptUnitPrice(strips).piasters * 3, strips.lineTotal.piasters);
  });
}
