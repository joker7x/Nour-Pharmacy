import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/more/drawer_book_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// The drawer page, drawn at 392 wide and 850 tall with the real Arabic and
/// icon fonts, so the picture he looks at is the screen the phone draws.
const double kWidth = 392;
const double kHeight = 850;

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

Widget frame(Widget child, ProviderContainer container) =>
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(kPalette),
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Directionality(textDirection: TextDirection.rtl, child: child),
      ),
    );

Item item(int id, String name, String price, String cost) => Item(
      id: id,
      itemCode: '10000$id',
      name: name,
      parts: 10,
      salesPrice: Money.parse(price),
      costPrice: Money.parse(cost),
      stockPacks: 24,
      expiryDate: '2027-09-30',
    );

/// A day at the counter, written the way the till writes it: twenty-nine
/// tickets of ordinary money, and three things paid out of the drawer.
Future<void> seedDay(MemoryPharmacyStore store, String day) async {
  final shelf = [
    item(1, 'أوجمنتين 1 جم', '87.50', '62.00'),
    item(2, 'كتافلام 50 مجم', '24.00', '18.00'),
    item(3, 'فولتارين إيمولجيل', '46.00', '34.00'),
  ];
  for (final it in shelf) {
    await store.upsertItem(it);
  }
  final amounts = <double>[
    87.50, 46.00, 24.00, 175.00, 133.50, 24.00, 87.50, 70.00, 46.00,
    111.50, 24.00, 87.50, 220.00, 46.00, 24.00, 133.50, 87.50, 46.00,
    96.00, 24.00, 175.00, 87.50, 46.00, 70.00, 24.00, 133.50, 87.50,
    46.00, 24.00,
  ];
  var n = 0;
  for (final amount in amounts) {
    n += 1;
    final total = Money.parse(amount.toStringAsFixed(2));
    final line = SaleLine(
      id: 'L$n',
      itemId: shelf[n % 3].id,
      name: shelf[n % 3].name,
      itemCode: shelf[n % 3].itemCode,
      parts: 10,
      packs: 1,
      units: 0,
      salesPrice: total,
      unitPrice: Money.zero,
      subtotal: total,
      discountBasisPoints: 0,
      discount: Money.zero,
      lineTotal: total,
      expiryDate: '2027-09-30',
      costPrice: shelf[n % 3].costPrice,
    );
    await store.insertTicketIfAbsent(PosTicket(
      id: 'T$n',
      ticketNumber: '$n',
      type: 'sale',
      date: day,
      time: '${9 + (n ~/ 5)}:${(n * 7 % 60).toString().padLeft(2, '0')}',
      createdAt: '$day ${9 + (n ~/ 5)}:00',
      shiftId: 1,
      cashierName: 'محمد',
      lines: [line],
      subtotal: total,
      discount: Money.zero,
      grandTotal: total,
      paidAmount: total,
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
    ));
  }
  for (final expense in const [
    ('exp-1', '09:40', 12000, 'توصيل', 'transport'),
    ('exp-2', '13:15', 4500, 'شاي ومياه', 'general'),
    ('exp-3', '19:20', 25000, 'صيانة التكييف', 'maintenance'),
    ('exp-4', '10:05', 8000, 'طلبية بوفيه', 'general'),
    ('exp-5', '16:45', 15000, 'بنزين', 'transport'),
    ('exp-6', '20:30', 6000, 'نظافة المحل', 'cleaning'),
  ]) {
    await store.insertExpenseIfAbsent(Expense(
      id: expense.$1,
      date: day,
      time: expense.$2,
      amount: Money(expense.$3),
      kind: expense.$5,
      note: expense.$4,
    ));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadFonts();
    Directory('screens').createSync(recursive: true);
  });

  testWidgets('the drawer book, his notebook', (tester) async {
    tester.view.physicalSize = const Size(kWidth * 2, kHeight * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    final day = '${now.year}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    final store = MemoryPharmacyStore();
    await store.upsertItem(item(9, 'حاجة', '10.00', '8.00'));
    await seedDay(store, day);
    // Yesterday closed on 1,240.00 counted, and that is what the drawer opens
    // with today: the money never leaves, it only moves.
    final yesterday = now.subtract(const Duration(days: 1));
    await store.insertShiftIfAbsent(Shift(
      id: 'shift-before',
      number: 40,
      date: '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-'
          '${yesterday.day.toString().padLeft(2, '0')}',
      openedAt: '09:00',
      closedAt: '23:10',
      cashierName: 'محمد',
      sales: Money.parse('3180.00'),
      returns: Money.zero,
      expenses: Money.parse('140.00'),
      expected: Money.parse('1240.00'),
      counted: Money.parse('1240.00'),
      opening: Money.parse('200.00'),
    ));

    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(frame(const DrawerBookScreen(), container));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screens/drawer-book.png'),
    );
  });

  testWidgets('the sheet he writes a line in', (tester) async {
    tester.view.physicalSize = const Size(kWidth * 2, kHeight * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    final day = '${now.year}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    final store = MemoryPharmacyStore();
    await seedDay(store, day);
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(frame(const DrawerBookScreen(), container));
    await tester.pumpAndSettle();
    await tester.tap(find.text('سطر جديد: داخل / خارج'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '75.00');
    await tester.enterText(find.byType(TextField).at(1), 'توصيل أوردر');
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screens/drawer-book-sheet.png'),
    );
  });

  testWidgets('a line he writes lands in the book and moves the drawer',
      (tester) async {
    tester.view.physicalSize = const Size(kWidth * 2, kHeight * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    final day = '${now.year}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    final store = MemoryPharmacyStore();
    await seedDay(store, day);
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(frame(const DrawerBookScreen(), container));
    await tester.pumpAndSettle();
    final before = (await store.expensesBetween(day, day)).length;

    // Money out of the drawer, written from the page.
    await tester.tap(find.text('سطر جديد: داخل / خارج'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '75.00');
    await tester.enterText(find.byType(TextField).at(1), 'توصيل أوردر');
    await tester.pumpAndSettle();
    await tester.tap(find.text('خارج 75.00'));
    await tester.pumpAndSettle();

    final after = await store.expensesBetween(day, day);
    expect(after.length, before + 1, reason: 'the line was written');
    final line = after.firstWhere((e) => e.note == 'توصيل أوردر');
    expect(line.amount, Money.parse('75.00'));
    expect(DrawerTotals.isIn(line), isFalse);

    // And money into it, which is the direction the till had no row for.
    await tester.tap(find.text('سطر جديد: داخل / خارج'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('داخل').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '300.00');
    await tester.enterText(find.byType(TextField).at(1), 'فكة من البيت');
    await tester.pumpAndSettle();
    await tester.tap(find.text('داخل 300.00'));
    await tester.pumpAndSettle();

    final drawer = DrawerTotals.of(await store.expensesBetween(day, day));
    expect(drawer.inCash, Money.parse('300.00'), reason: 'the cash he put in');
    expect(drawer.outCash.piasters, greaterThan(0));
  });
}
