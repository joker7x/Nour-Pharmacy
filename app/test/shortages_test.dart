import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';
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

Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    final bytes = File(file).readAsBytesSync();
    arabic.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await arabic.load();
  final root =
      Platform.environment['FLUTTER_ROOT'] ?? '/downloads/toolchain/flutter';
  final icons = File(
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
    await loader.load();
  }
}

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
    child: MaterialApp(
      theme: buildTheme(kPalette),
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: ShortagesScreen(),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  return container;
}

void main() {
  setUpAll(() async {
    await loadFonts();
    Directory('screens').createSync(recursive: true);
  });

  testWidgets('typing suggests his own items, and a pick carries the item id',
      (tester) async {
    final container = await open(tester);
    final store = container.read(storeProvider);

    await tester.enterText(find.byType(TextField), 'أوجم');
    await tester.pumpAndSettle();
    expect(find.text('أوجمنتين 1 جم'), findsWidgets);

    await tester.tap(find.text('أوجمنتين 1 جم').first);
    await tester.pumpAndSettle();

    final today = todayKey(DateTime.now());
    final notes = await store.shortageNotesBetween(today, today);
    expect(notes, hasLength(1));
    expect(notes.first.name, 'أوجمنتين 1 جم');
    expect(notes.first.itemId, 1);
  });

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

  testWidgets('a line he wrote can be swiped away, and comes back if he wants',
      (tester) async {
    final container = await open(tester);
    final store = container.read(storeProvider);
    await tester.enterText(find.byType(TextField), 'شراب تاسيتين');
    await tester.tap(find.text('إضافة'));
    await tester.pumpAndSettle();
    expect(find.text('شراب تاسيتين'), findsOneWidget);

    await tester.drag(find.text('شراب تاسيتين'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    final today = todayKey(DateTime.now());
    expect(await store.shortageNotesBetween(today, today), isEmpty);
    expect(find.text('شراب تاسيتين'), findsNothing);
    expect(find.text('رجّعه'), findsOneWidget);

    await tester.tap(find.text('رجّعه'));
    await tester.pumpAndSettle();
    expect(await store.shortageNotesBetween(today, today), hasLength(1));
    expect(find.text('شراب تاسيتين'), findsOneWidget);
  });

  testWidgets('a line opens for editing: name, how many, and a note',
      (tester) async {
    final container = await open(tester);
    final store = container.read(storeProvider);
    await tester.enterText(find.byType(TextField), 'شراب تاسيتين');
    await tester.tap(find.text('إضافة'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('شراب تاسيتين'));
    await tester.pumpAndSettle();
    expect(find.text('تعديل السطر'), findsOneWidget);

    // Three short, and the company it is ordered from. The plus inside the
    // sheet is the second one on the screen; the first belongs to the page.
    await tester.tap(find.byIcon(Icons.add_rounded).last);
    await tester.tap(find.byIcon(Icons.add_rounded).last);
    await tester.enterText(
        find.widgetWithText(TextField, 'ملاحظة (اختياري)'), 'ابن سينا');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    final today = todayKey(DateTime.now());
    final notes = await store.shortageNotesBetween(today, today);
    expect(notes, hasLength(1));
    expect(notes.first.quantity, 3);
    expect(notes.first.note, 'ابن سينا');
    expect(find.textContaining('ابن سينا'), findsOneWidget);
    expect(find.text('3'), findsWidgets);
  });

  testWidgets('a line the till wrote can be cleared too', (tester) async {
    final store = shop();
    final today = todayKey(DateTime.now());
    await store.insertShortageNoteIfAbsent(ShortageNote(
      id: 'sale-1',
      date: today,
      time: '19:32',
      name: 'أوجمنتين 1 جم',
      itemId: 1,
      source: 'sale',
    ));
    await open(tester, store: store);
    expect(find.text('أوجمنتين 1 جم'), findsOneWidget);

    await tester.tap(find.text('أوجمنتين 1 جم'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مسح السطر'));
    await tester.pumpAndSettle();
    expect(await store.shortageNotesBetween(today, today), isEmpty);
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
