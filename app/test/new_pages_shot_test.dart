import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/more/fast_movers_screen.dart';
import 'package:pharmacy_app/features/more/invoice_labels_screen.dart';
import 'package:pharmacy_app/features/more/stock_count_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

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

final _items = [
  Item(
    id: 1,
    itemCode: '6224000437435',
    name: 'أوجمنتين 1 جم',
    parts: 10,
    salesPrice: Money.parse('87.50'),
    costPrice: Money.parse('62.00'),
    stockPacks: 24,
    minStockAlert: 10,
    expiryDate: '2027-09-30',
  ),
  Item(
    id: 2,
    itemCode: '6224000437436',
    name: 'كتافلام 50 مجم',
    parts: 10,
    salesPrice: Money.parse('24.00'),
    costPrice: Money.parse('17.40'),
    stockPacks: 18,
    minStockAlert: 20,
    expiryDate: '2027-03-31',
  ),
  Item(
    id: 3,
    itemCode: '6224000437437',
    name: 'فولتارين إيمولجيل',
    parts: 1,
    salesPrice: Money.parse('46.00'),
    costPrice: Money.parse('34.00'),
    stockPacks: 9,
    minStockAlert: 5,
    expiryDate: '2027-06-30',
  ),
];

PosTicket _ticket(String id, String number, DateTime at, List<(int, int)> lines) {
  final saleLines = <SaleLine>[];
  var index = 0;
  for (final line in lines) {
    final item = _items.firstWhere((candidate) => candidate.id == line.$1);
    saleLines.add(SaleLine.price(
        id: '$id-${index++}', item: item, packs: line.$2));
  }
  final total = saleLines.fold(Money.zero, (sum, line) => sum + line.lineTotal);
  final day = '${at.year}-${at.month.toString().padLeft(2, '0')}-'
      '${at.day.toString().padLeft(2, '0')}';
  return PosTicket(
    id: id,
    ticketNumber: number,
    type: 'cash',
    date: day,
    time: '10:00',
    createdAt: at.toIso8601String(),
    shiftId: 1,
    cashierName: 'محمد',
    lines: saleLines,
    subtotal: total,
    discount: Money.zero,
    grandTotal: total,
    paidAmount: total,
    changeAmount: Money.zero,
    paymentMethod: 'cash',
    status: 'paid',
  );
}

Future<MemoryPharmacyStore> shop() async {
  final store = MemoryPharmacyStore();
  await store.setAppSetting('shop_name', 'صيدلية النور');
  for (final item in _items) {
    await store.upsertItem(item);
  }
  final now = DateTime.now();
  await store.insertTicketIfAbsent(_ticket(
      't1', '1001', now.subtract(const Duration(days: 2)), [(1, 4), (2, 1)]));
  await store.insertTicketIfAbsent(_ticket(
      't2', '1002', now.subtract(const Duration(days: 5)), [(1, 3)]));
  await store.insertTicketIfAbsent(_ticket(
      't3', '1003', now.subtract(const Duration(days: 9)), [(3, 12), (2, 2)]));
  await store.insertTicketIfAbsent(_ticket(
      't4', '1004', now.subtract(const Duration(days: 20)), [(2, 6)]));
  await store.insertPurchaseIfAbsent(PurchaseInvoice(
    id: 'p1',
    invoiceCode: '4417',
    vendorId: 1,
    vendorName: 'ابن سينا فارما',
    invoiceDate: '2026-12-23',
    time: '09:20',
    lines: [
      PurchaseLine.price(id: 'p1-1', item: _items[0], packs: 5, bonus: 1),
      PurchaseLine.price(id: 'p1-2', item: _items[1], packs: 3),
      PurchaseLine.price(id: 'p1-3', item: _items[2], packs: 12),
    ],
    subtotal: Money.parse('1000.00'),
    taxTotal: Money.zero,
    discountTotal: Money.zero,
    grandTotal: Money.parse('1000.00'),
    status: 'received',
  ));
  return store;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadFonts();
    Directory('screens').createSync(recursive: true);
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)));
      await tester.pump(const Duration(milliseconds: 30));
    }
  }

  testWidgets('the three new pages, at 392 x 850', (tester) async {
    tester.view.physicalSize = const Size(kWidth * 2, kHeight * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final store = await shop();
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    // لواصق الفاتورة: the invoice that was just saved.
    final invoice = await store.purchaseById('p1');
    await tester.pumpWidget(frame(InvoiceLabelsScreen(invoice: invoice), container));
    await settle(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screens/invoice_labels.png'));

    // جرد المخزون: two items found and counted, one short and one over.
    await tester.pumpWidget(frame(const StockCountScreen(), container));
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'أوجمنتين');
    await settle(tester);
    await tester.tap(find.text('أوجمنتين 1 جم').last);
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'كتافلام');
    await settle(tester);
    await tester.tap(find.text('كتافلام 50 مجم').last);
    await settle(tester);
    final counted = find.byType(TextField).at(1);
    await tester.enterText(counted, '15');
    await settle(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screens/stock_count.png'));

    // الأصناف اللي بتتحرك: his own tickets, ranked.
    await tester.pumpWidget(frame(const FastMoversScreen(), container));
    await settle(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screens/fast_movers.png'));
  });
}
