import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/more/shortages_screen.dart';
import 'package:pharmacy_app/features/sale/sale_controller.dart';
import 'package:pharmacy_app/widgets/common.dart' show todayKey;

/// النواقص is his paper notebook: one page per day, a name he types by hand,
/// and the till writing down what it ran out of.
MemoryPharmacyStore shop({int stockPacks = 1}) => MemoryPharmacyStore(
      items: [
        Item(
          id: 1,
          itemCode: '100001',
          name: 'أوجمنتين 1 جم',
          parts: 10,
          salesPrice: Money.parse('87.50'),
          costPrice: Money.parse('62.00'),
          stockPacks: stockPacks,
          minStockAlert: 5,
          expiryDate: '2027-09-30',
        ),
      ],
      vendors: [const Vendor(id: 1, name: 'ابن سينا للتوزيع')],
    );

Future<ProviderContainer> open(WidgetTester tester,
    {MemoryPharmacyStore? store}) async {
  tester.view.physicalSize = const Size(392 * 2, 850 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [storeProvider.overrideWithValue(store ?? shop())],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: const MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: ShortagesScreen(),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('a name typed by hand lands on today\'s page only',
      (tester) async {
    final container = await open(tester);
    final store = container.read(storeProvider);

    expect(find.text('الصفحة فاضية · اكتب الصنف اللي خلص تحت'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'شراب تاسيتين');
    await tester.tap(find.text('إضافة'));
    await tester.pumpAndSettle();

    final today = todayKey(DateTime.now());
    final todayNotes = await store.shortageNotesBetween(today, today);
    expect(todayNotes, hasLength(1));
    expect(todayNotes.first.name, 'شراب تاسيتين');
    expect(todayNotes.first.source, 'manual');
    expect(find.text('شراب تاسيتين'), findsOneWidget);

    // Yesterday is its own page, and it is still empty.
    await tester.tap(find.byTooltip('اليوم اللي قبله'));
    await tester.pumpAndSettle();
    expect(find.text('شراب تاسيتين'), findsNothing);
    expect(find.text('الصفحة فاضية · اكتب الصنف اللي خلص تحت'), findsOneWidget);

    // And today is still there when he comes back.
    await tester.tap(find.byTooltip('اليوم اللي بعده'));
    await tester.pumpAndSettle();
    expect(find.text('شراب تاسيتين'), findsOneWidget);
  });

  test('a sale that runs a box out writes it in the notebook', () async {
    final store = shop();
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    final items = await store.allItems();
    final controller = container.read(saleControllerProvider.notifier);
    controller.addItem(items.first, packs: 1);
    final ticket = await controller.save(shiftId: 1, cashier: 'محمد');
    expect(ticket, isNotNull);

    final today = todayKey(DateTime.now());
    final notes = await store.shortageNotesBetween(today, today);
    expect(notes, hasLength(1));
    expect(notes.first.source, 'sale');
    expect(notes.first.name, 'أوجمنتين 1 جم');
    expect(notes.first.itemId, 1);
  });

  test('an item still on the shelf is not written down', () async {
    final store = shop(stockPacks: 4);
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    final items = await store.allItems();
    final controller = container.read(saleControllerProvider.notifier);
    controller.addItem(items.first, packs: 1);
    await controller.save(shiftId: 1, cashier: 'محمد');

    final today = todayKey(DateTime.now());
    expect(await store.shortageNotesBetween(today, today), isEmpty);
  });
}
