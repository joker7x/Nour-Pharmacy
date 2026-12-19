import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/more/reports_screen.dart';
import 'package:pharmacy_app/features/more/shift_screen.dart';
import 'package:pharmacy_app/features/more/shortages_screen.dart';
import 'package:pharmacy_app/features/purchase/purchase_archive_screen.dart';
import 'package:pharmacy_app/features/purchase/purchase_controller.dart';
import 'package:pharmacy_app/features/receipt/receipt_screen.dart';
import 'package:pharmacy_app/features/sale/sale_controller.dart';
import 'package:pharmacy_app/features/sale/sale_screen.dart';
import 'package:pharmacy_app/features/purchase/purchase_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';
import 'package:pharmacy_app/widgets/common.dart' show todayKey;

/// The screens he has not seen yet, shot at 392 wide and 850 tall with the
/// real Arabic font and the real icon font, so what the picture shows is what
/// the phone draws.
const double kWidth = 392;
const double kHeight = 850;

Item item(int id, String name, String cost,
        {int stock = 24, int parts = 10, String price = '87.50'}) =>
    Item(
      id: id,
      itemCode: '10000$id',
      name: name,
      parts: parts,
      salesPrice: Money.parse(price),
      costPrice: Money.parse(cost),
      stockPacks: stock,
      minStockAlert: 10,
      expiryDate: '2027-09-30',
    );

MemoryPharmacyStore designStore() => MemoryPharmacyStore(
      items: [
        item(1, 'أوجمنتين 1 جم', '62.00'),
        item(2, 'فولتارين كريم', '34.00', stock: 6, parts: 1, price: '46.00'),
        item(3, 'فولتارين إيمولجيل', '34.00', stock: 0),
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

  // The icon font that ships with the SDK: without it every icon draws as an
  // empty box and the picture proves nothing about the screen.
  final root = Platform.environment['FLUTTER_ROOT'] ?? '/downloads/toolchain/flutter';
  final icons = File(
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    final bytes = icons.readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

Widget frame(Widget child, ProviderContainer container) {
  return UncontrolledProviderScope(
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
}

void main() {
  setUpAll(() async {
    await loadFonts();
    Directory('screens').createSync(recursive: true);
  });

  Future<ProviderContainer> mount(
    WidgetTester tester,
    Widget child, {
    MemoryPharmacyStore? store,
    Future<void> Function(ProviderContainer)? prepare,
  }) async {
    tester.view.physicalSize = const Size(kWidth * 2, kHeight * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final shop = store ?? designStore();
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(shop)],
    );
    addTearDown(container.dispose);
    if (prepare != null) await prepare(container);
    await tester.pumpWidget(frame(child, container));
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screens/$name.png'),
    );
  }

  testWidgets('receipt with print, share and picture', (tester) async {
    final store = designStore();
    late PosTicket ticket;
    await mount(tester, const SizedBox(), store: store, prepare: (container) async {
      final items = await container.read(storeProvider).allItems();
      final c = container.read(saleControllerProvider.notifier);
      c.addItem(items[0], packs: 2);
      c.addItem(items[1]);
      final saved = await c.save(shiftId: 1, cashier: 'محمد');
      // The receipt prints the ticket's clock. Pin it, or the golden moves
      // every minute and the test fails on a run that changed nothing.
      ticket = PosTicket(
        id: saved!.id,
        ticketNumber: saved.ticketNumber,
        type: saved.type,
        date: '18/12/2026',
        time: '21:30',
        createdAt: saved.createdAt,
        shiftId: saved.shiftId,
        cashierName: saved.cashierName,
        lines: saved.lines,
        subtotal: saved.subtotal,
        discount: saved.discount,
        grandTotal: saved.grandTotal,
        paidAmount: saved.paidAmount,
        changeAmount: saved.changeAmount,
        paymentMethod: saved.paymentMethod,
        status: saved.status,
      );
    });
    await mount(tester, ReceiptScreen(ticket: ticket), store: store);
    await shot(tester, 'new-receipt');
  });

  testWidgets('purchase archive with an item picked', (tester) async {
    final store = designStore();
    final line = PurchaseLine.price(
      id: 'l1',
      item: item(1, 'أوجمنتين 1 جم', '62.00'),
      packs: 10,
    );
    await store.insertPurchaseIfAbsent(PurchaseInvoice(
      id: 'p1',
      invoiceCode: '87774',
      vendorId: 1,
      vendorName: 'ابن سينا للتوزيع',
      invoiceDate: todayKey(DateTime.now()),
      time: '11:20',
      lines: [line],
      subtotal: line.lineTotal,
      taxTotal: Money.zero,
      discountTotal: Money.zero,
      grandTotal: line.lineTotal,
      status: 'received',
    ));
    await mount(tester, const PurchaseArchiveScreen(), store: store);
    await tester.tap(find.text('الصنف'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('أوجمنتين 1 جم').last);
    await tester.pumpAndSettle();
    await shot(tester, 'new-purchase-archive-item');
  });

  testWidgets('purchase archive row menu', (tester) async {
    final store = MemoryPharmacyStore();
    final line = PurchaseLine.price(
      id: 'l1',
      item: item(1, 'أوجمنتين 1 جم', '62.00'),
      packs: 10,
    );
    await store.insertPurchaseIfAbsent(PurchaseInvoice(
      id: 'p1',
      invoiceCode: '87774',
      vendorId: 1,
      vendorName: 'ابن سينا للتوزيع',
      invoiceDate: todayKey(DateTime.now()),
      time: '11:20',
      lines: [line],
      subtotal: line.lineTotal,
      taxTotal: Money.zero,
      discountTotal: Money.zero,
      grandTotal: line.lineTotal,
      status: 'received',
    ));
    await mount(tester, const PurchaseArchiveScreen(), store: store);
    await tester.pumpAndSettle();
    // Tapping the row opens its lines; a long press still brings up تعديل / إلغاء.
    await tester.longPress(find.textContaining('فاتورة رقم 87774'));
    await tester.pumpAndSettle();
    await shot(tester, 'new-purchase-archive-menu');
  });

  testWidgets('supplier line discount sheet', (tester) async {
    await mount(
      tester,
      const PurchaseScreen(),
      prepare: (container) async {
        final items = await container.read(storeProvider).allItems();
        final c = container.read(purchaseControllerProvider.notifier);
        c.addItem(items[0]);
        c.update(0, (line) => line.copyWith(packs: 10));
      },
    );
    // The chip carries the word alone now, no percent glyph.
    await tester.tap(find.text('خصم').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, '0'), '5');
    await tester.pumpAndSettle();
    await shot(tester, 'new-line-discount-sheet');
  });

  testWidgets('shortages notebook with a line on today page', (tester) async {
    // Written with a fixed time so the picture is the same every run; the
    // typing itself is covered by the notebook's own tests.
    final store = designStore();
    await store.insertShortageNoteIfAbsent(ShortageNote(
      id: 'n1',
      date: todayKey(DateTime.now()),
      time: '09:15',
      name: 'شراب تاسيتين',
    ));
    await store.insertShortageNoteIfAbsent(ShortageNote(
      id: 'n2',
      date: todayKey(DateTime.now()),
      time: '13:40',
      name: 'أوجمنتين 1 جم',
      itemId: 1,
      source: 'sale',
    ));
    await mount(tester, const ShortagesScreen(), store: store);
    await shot(tester, 'new-shortages-notebook');
  });

  for (final period in const ['اليوم', 'الأسبوع', 'أسبوعين', 'الشهر']) {
    testWidgets('reports $period', (tester) async {
      final store = designStore();
      final today = todayKey(DateTime.now());
      // Yesterday's shift left 10,000 in the drawer: the period opens on it,
      // exactly as the shift screen shows.
      await store.insertShiftIfAbsent(Shift(
        id: 'shift-prev',
        number: 3,
        date: todayKey(DateTime.now().subtract(const Duration(days: 1))),
        openedAt: '',
        closedAt: '22:00',
        cashierName: 'د/محمد وجيه',
        sales: Money.parse('400.00'),
        returns: Money.zero,
        expenses: Money.zero,
        expected: Money.parse('10000.00'),
        counted: Money.parse('10000.00'),
      ));
      await store.insertTicketIfAbsent(PosTicket(
        id: 't1',
        ticketNumber: '1',
        type: 'cash',
        date: today,
        time: '10:00',
        createdAt: today,
        shiftId: 1,
        cashierName: 'محمد',
        lines: [
          SaleLine.price(
              id: 't1-l1', item: item(1, 'أوجمنتين 1 جم', '62.00'), packs: 6),
          SaleLine.price(
              id: 't1-l2', item: item(2, 'كتافلام 50 مجم', '17.40'), packs: 1),
        ],
        subtotal: Money.parse('573.50'),
        discount: Money.zero,
        grandTotal: Money.parse('573.50'),
        paidAmount: Money.parse('573.50'),
        changeAmount: Money.zero,
        paymentMethod: 'cash',
        status: 'completed',
      ));
      // The same expenses the shift shot carries, so the two screens agree.
      await store.insertExpenseIfAbsent(Expense(
        id: 'e1',
        date: todayKey(DateTime.now()),
        time: '12:00',
        amount: Money.parse('1500.00'),
        kind: 'طلبية',
      ));
      await store.insertExpenseIfAbsent(Expense(
        id: 'e2',
        date: todayKey(DateTime.now()),
        time: '13:00',
        amount: Money.parse('1800.00'),
        kind: 'إيجار',
      ));
      await mount(tester, const ReportsScreen(), store: store);
      if (period != 'اليوم') {
        await tester.tap(find.text(period));
        await tester.pumpAndSettle();
      }
      await shot(tester, 'new-reports-${period == 'اليوم' ? 'day' : period == 'الأسبوع' ? 'week' : period == 'أسبوعين' ? 'two-weeks' : 'month'}');
    });
  }

  testWidgets('sale with a strip line and a box line', (tester) async {
    await mount(
      tester,
      const SaleScreen(),
      prepare: (container) async {
        final items = await container.read(storeProvider).allItems();
        final c = container.read(saleControllerProvider.notifier);
        c.scan(items[0]);
        c.scan(items[0]);
        c.scan(items[1]);
      },
    );
    await shot(tester, 'new-sale-lines');
  });

  testWidgets('sale line mid swipe', (tester) async {
    await mount(
      tester,
      const SaleScreen(),
      prepare: (container) async {
        final items = await container.read(storeProvider).allItems();
        final c = container.read(saleControllerProvider.notifier);
        c.scan(items[0]);
        c.scan(items[0]);
        c.scan(items[1]);
      },
    );
    final gesture = await tester.startGesture(
        tester.getCenter(find.text('أوجمنتين 1 جم')));
    // Walk the finger across so the delete reveal is on screen when the shot
    // is taken.
    for (var step = 0; step < 8; step++) {
      await gesture.moveBy(const Offset(-20, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(const Duration(milliseconds: 120));
    await shot(tester, 'new-sale-swipe');
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('sale line switched to a box', (tester) async {
    await mount(
      tester,
      const SaleScreen(),
      prepare: (container) async {
        final items = await container.read(storeProvider).allItems();
        final c = container.read(saleControllerProvider.notifier);
        c.scan(items[0]);
        c.scan(items[0]);
      },
    );
    await tester.tap(find.text('شريط'));
    await tester.pumpAndSettle();
    await shot(tester, 'new-sale-box-line');
  });

  testWidgets('sale after a swipe delete, undo showing', (tester) async {
    await mount(
      tester,
      const SaleScreen(),
      prepare: (container) async {
        final items = await container.read(storeProvider).allItems();
        final c = container.read(saleControllerProvider.notifier);
        c.scan(items[0]);
        c.scan(items[0]);
        c.scan(items[1]);
      },
    );
    await tester.drag(find.text('أوجمنتين 1 جم'), const Offset(-400, 0));
    await tester.pumpAndSettle();
    await shot(tester, 'new-sale-deleted');
  });

  testWidgets('shift open', (tester) async {
    final store = designStore();
    final today = todayKey(DateTime.now());
    await store.insertShiftIfAbsent(Shift(
      id: 'shift-prev',
      number: 3,
      date: todayKey(DateTime.now().subtract(const Duration(days: 1))),
      openedAt: '',
      closedAt: '22:00',
      cashierName: 'د/محمد وجيه',
      sales: Money.parse('400.00'),
      returns: Money.zero,
      expenses: Money.zero,
      expected: Money.parse('10000.00'),
      counted: Money.parse('10000.00'),
    ));
    await store.insertExpenseIfAbsent(Expense(
      id: 'e1',
      date: today,
      time: '12:00',
      amount: Money.parse('1500.00'),
      kind: 'طلبية',
    ));
    await store.insertExpenseIfAbsent(Expense(
      id: 'e2',
      date: today,
      time: '13:00',
      amount: Money.parse('1800.00'),
      kind: 'إيجار',
    ));
    await mount(tester, const ShiftScreen(), store: store);
    await shot(tester, 'new-shift-open');
  });

  testWidgets('shift closed', (tester) async {
    final store = designStore();
    final today = todayKey(DateTime.now());
    await store.insertShiftIfAbsent(Shift(
      id: 'shift-$today',
      number: 4,
      date: today,
      openedAt: today,
      closedAt: '21:30',
      cashierName: 'د/محمد وجيه',
      sales: Money.parse('573.50'),
      returns: Money.zero,
      expenses: Money.parse('3300.00'),
      expected: Money.parse('7273.50'),
      counted: Money.parse('7270.00'),
      opening: Money.parse('10000.00'),
    ));
    await store.insertExpenseIfAbsent(Expense(
      id: 'e1',
      date: today,
      time: '12:00',
      amount: Money.parse('1500.00'),
      kind: 'طلبية',
    ));
    await store.insertExpenseIfAbsent(Expense(
      id: 'e2',
      date: today,
      time: '13:00',
      amount: Money.parse('1800.00'),
      kind: 'إيجار',
    ));
    await store.insertTicketIfAbsent(PosTicket(
      id: 't-closed',
      ticketNumber: '9',
      type: 'cash',
      date: today,
      time: '10:00',
      createdAt: today,
      shiftId: 4,
      cashierName: 'د/محمد وجيه',
      lines: [
        SaleLine.price(
            id: 't-closed-l1', item: item(1, 'أوجمنتين 1 جم', '62.00'), packs: 6),
      ],
      subtotal: Money.parse('573.50'),
      discount: Money.zero,
      grandTotal: Money.parse('573.50'),
      paidAmount: Money.parse('573.50'),
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
    ));
    await mount(tester, const ShiftScreen(), store: store);
    await shot(tester, 'new-shift-closed');
  });
}
