import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/inventory/item_history_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// حركة الصنف: the four numbers he asks at the counter, and the invoices behind
/// them. The store here is a memory store, so every number in the shot is one
/// this test put there.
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

Item augmantin() => Item(
      id: 7,
      itemCode: '6224008407430',
      name: 'أوجمنتين 1 جم',
      parts: 2,
      salesPrice: Money.parse('87.50'),
      costPrice: Money.parse('62.00'),
      stockPacks: 24,
      expiryDate: '2028-06-30',
    );

PosTicket sale(String id, String number, String date,
        {int packs = 2, String? customer, String type = 'cash'}) =>
    PosTicket(
      id: id,
      ticketNumber: number,
      type: type,
      date: date,
      time: '19:32',
      createdAt: '2026-12-19T19:32:00',
      shiftId: 1,
      cashierName: 'محمد',
      customerName: customer,
      lines: [
        SaleLine(
          id: '$id-1',
          itemId: 7,
          name: 'أوجمنتين 1 جم',
          itemCode: '6224008407430',
          parts: 2,
          packs: packs,
          units: 0,
          salesPrice: Money.parse('87.50'),
          unitPrice: Money.parse('43.75'),
          discountBasisPoints: 0,
          subtotal: Money.parse('87.50').times(packs),
          discount: Money.zero,
          lineTotal: Money.parse('87.50').times(packs),
          expiryDate: '2028-06-30',
          costPrice: Money.parse('62.00'),
        ),
      ],
      subtotal: Money.parse('87.50').times(packs),
      discount: Money.zero,
      grandTotal: Money.parse('87.50').times(packs),
      paidAmount: Money.parse('87.50').times(packs),
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
    );

PurchaseInvoice purchase(String id, String code, String date, int packs) =>
    PurchaseInvoice(
      id: id,
      invoiceCode: code,
      vendorId: 1,
      vendorName: 'ابن سينا للتوزيع',
      invoiceDate: date,
      time: '10:00',
      lines: [
        PurchaseLine(
          id: '$id-1',
          itemId: 7,
          name: 'أوجمنتين 1 جم',
          itemCode: '6224008407430',
          parts: 2,
          packs: packs,
          units: 0,
          bonus: 0,
          salesPrice: Money.parse('87.50'),
          costPrice: Money.parse('62.00'),
          tradeDiscountBasisPoints: 0,
          extraDiscountBasisPoints: 0,
          tax: Money.zero,
          lineTotal: Money.parse('62.00').times(packs),
          expiryDate: '2028-06-30',
        ),
      ],
      subtotal: Money.parse('62.00').times(packs),
      taxTotal: Money.zero,
      discountTotal: Money.zero,
      grandTotal: Money.parse('62.00').times(packs),
      status: 'received',
    );

void main() {
  setUpAll(() async {
    await loadFonts();
    Directory('screens').createSync(recursive: true);
  });

  Future<void> mount(WidgetTester tester, MemoryPharmacyStore store) async {
    tester.view.physicalSize = const Size(kWidth * 2, kHeight * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
        frame(ItemHistoryScreen(item: augmantin()), container));
    await tester.pumpAndSettle();
  }

  MemoryPharmacyStore stocked() => MemoryPharmacyStore(items: [augmantin()]);

  testWidgets('every invoice the item was on, and the numbers', (tester) async {
    final store = stocked();
    await store.insertTicketIfAbsent(
        sale('t1', '49244', '19/12/2026', packs: 2, customer: 'أحمد'));
    await store.insertTicketIfAbsent(sale('t2', '49240', '18/12/2026', packs: 1));
    await store.insertTicketIfAbsent(
        sale('t3', '49230', '10/12/2026', packs: 1, type: 'return'));
    await store.savePurchase(purchase('p1', '87774', '01/12/2026', 12));
    await mount(tester, store);

    // Two sales of three boxes between them, one return, one purchase.
    expect(find.text('اتبيع'), findsOneWidget);
    expect(find.textContaining('علب'), findsWidgets);
    expect(find.text('فاتورة 49244'), findsOneWidget);
    expect(find.text('آخر سعر بيع · ج.م'), findsOneWidget);
    // The unit is written once, on the label, and the figures under it are
    // bare - so the two prices line up and nothing repeats.
    expect(find.text('87.50'), findsWidgets);
    expect(find.text('آخر سعر بيع · ج.م'), findsOneWidget);
    // One unit on the page, and it is on the label. (The item's own name ends
    // in «جم» for grams, which is not the unit and must not be counted.)
    expect(find.textContaining('ج.م'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screens/item-history.png'));
  });

  testWidgets('the buying side is one tap away', (tester) async {
    final store = stocked();
    await store.savePurchase(purchase('p1', '87774', '01/12/2026', 12));
    await mount(tester, store);
    await tester.tap(find.textContaining('المشتريات'));
    await tester.pumpAndSettle();
    expect(find.text('فاتورة 87774'), findsOneWidget);
    expect(find.textContaining('ابن سينا'), findsOneWidget);
  });
}
