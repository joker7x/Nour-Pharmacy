import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/sale/sale_controller.dart';
import 'package:pharmacy_app/features/sale/sale_screen.dart';

/// Selling is scan then save: no unit sheet before a line, one tap to flip a
/// line between شريط and علبة, and a way back after a delete.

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

Item cream() => Item(
      id: 2,
      itemCode: '100002',
      name: 'فولتارين إيمولجيل',
      parts: 1,
      salesPrice: Money.parse('46.00'),
      costPrice: Money.parse('34.00'),
      stockPacks: 9,
      expiryDate: '2027-02-28',
    );

ProviderContainer container() {
  final store = MemoryPharmacyStore(items: [pill(), cream()]);
  final c = ProviderContainer(overrides: [storeProvider.overrideWithValue(store)]);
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
      home: Directionality(textDirection: TextDirection.rtl, child: SaleScreen()),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  test('a scanned item is one line at its own unit, and again counts one more',
      () {
    final c = container();
    final controller = c.read(saleControllerProvider.notifier);
    controller.scan(pill());
    var state = c.read(saleControllerProvider);
    expect(state.lines, hasLength(1));
    // A strip for an item that splits, one of it, and no sheet in the way.
    expect(state.lines.first.units, 1);
    expect(state.lines.first.packs, 0);

    controller.scan(pill());
    state = c.read(saleControllerProvider);
    expect(state.lines, hasLength(1));
    expect(state.lines.first.units, 2);

    // An item that does not split comes in as a whole box.
    controller.scan(cream());
    state = c.read(saleControllerProvider);
    expect(state.lines, hasLength(2));
    expect(state.lines.last.packs, 1);
    expect(state.lines.last.units, 0);
  });

  test('the unit chip flips the whole line and keeps the count', () {
    final c = container();
    final controller = c.read(saleControllerProvider.notifier);
    controller.scan(pill());
    controller.scan(pill());
    controller.scan(pill());

    controller.setUnit(0, SaleUnit.pack);
    final line = c.read(saleControllerProvider).lines.first;
    expect(line.packs, 3);
    expect(line.units, 0);

    controller.setUnit(0, SaleUnit.strip);
    final back = c.read(saleControllerProvider).lines.first;
    expect(back.units, 3);
    expect(back.packs, 0);
  });

  testWidgets('a line can be deleted and put back within five seconds',
      (tester) async {
    final c = container();
    final controller = c.read(saleControllerProvider.notifier);
    controller.scan(pill());
    controller.scan(cream());
    await open(tester, c);
    expect(find.text('أوجمنتين 1 جم'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
    await tester.pumpAndSettle();
    expect(c.read(saleControllerProvider).lines, hasLength(1));
    expect(find.text('رجّعه'), findsOneWidget);

    await tester.tap(find.text('رجّعه'));
    await tester.pumpAndSettle();
    expect(c.read(saleControllerProvider).lines, hasLength(2));
  });
}
