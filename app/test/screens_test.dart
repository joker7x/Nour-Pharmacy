import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/home/home_screen.dart';
import 'package:pharmacy_app/features/inventory/inventory_screen.dart';
import 'package:pharmacy_app/features/invoices/invoices_screen.dart';
import 'package:pharmacy_app/features/placeholder/placeholder_screen.dart';
import 'package:pharmacy_app/features/purchase/purchase_controller.dart';
import 'package:pharmacy_app/features/purchase/purchase_screen.dart';
import 'package:pharmacy_app/features/receipt/receipt_screen.dart';
import 'package:pharmacy_app/features/sale/sale_controller.dart';
import 'package:pharmacy_app/features/sale/sale_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// Screenshots of the real screens at the width his phone actually reports:
/// 1080 x 2400 at DPR 3 is 360 dp tall by 800 dp, but the logical width he
/// reads at is 392. Every shot here is 392 wide, 850 tall, at 2x.
const double kWidth = 392;
const double kHeight = 850;

MemoryPharmacyStore designStore() => MemoryPharmacyStore(
      items: [
        Item(
          id: 1,
          itemCode: '100001',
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
          itemCode: '100002',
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
          itemCode: '100003',
          name: 'فولتارين إيمولجيل',
          parts: 10,
          salesPrice: Money.parse('46.00'),
          costPrice: Money.parse('34.00'),
          stockPacks: 9,
          minStockAlert: 10,
          expiryDate: '2027-02-28',
        ),
        Item(
          id: 4,
          itemCode: '100004',
          name: 'سيتال 500 مجم',
          parts: 10,
          salesPrice: Money.parse('12.50'),
          costPrice: Money.parse('8.50'),
          stockPacks: 31,
          minStockAlert: 26,
          expiryDate: '2027-01-31',
        ),
      ],
      vendors: [
        const Vendor(
          id: 1,
          name: 'مكتب فارماكان',
          minimumOrder: Money(150000),
        ),
      ],
    );

Future<void> loadFonts() async {
  final loader = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    final bytes = File(file).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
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
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: child,
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadFonts();
    Directory('screens').createSync(recursive: true);
  });

  Future<ProviderContainer> shoot(
    WidgetTester tester,
    String name,
    Widget Function(ProviderContainer) build,
    Future<void> Function(ProviderContainer)? prepare,
  ) async {
    tester.view.physicalSize = const Size(kWidth * 2, kHeight * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final store = designStore();
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    if (prepare != null) await prepare(container);

    await tester.pumpWidget(frame(build(container), container));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screens/$name.png'),
    );
    return container;
  }

  testWidgets('home', (tester) async {
    await shoot(tester, 'home', (_) => const HomeScreen(), null);
  });

  testWidgets('sale with three items', (tester) async {
    await shoot(
      tester,
      'sale',
      (_) => const SaleScreen(),
      (container) async {
        final items = await container.read(storeProvider).allItems();
        final c = container.read(saleControllerProvider.notifier);
        c.addItem(items[0], packs: 2);
        c.addItem(items[1]);
        c.addItem(items[2]);
        c.setDiscount(1, 1000);
      },
    );
  });

  testWidgets('receipt after a saved sale', (tester) async {
    PosTicket? ticket;
    await shoot(
      tester,
      'receipt',
      (_) => ReceiptScreen(ticket: ticket!),
      (container) async {
        final items = await container.read(storeProvider).allItems();
        final c = container.read(saleControllerProvider.notifier);
        c.addItem(items[0], packs: 2);
        c.addItem(items[1]);
        c.addItem(items[2]);
        c.setDiscount(1, 1000);
        ticket = await c.save(shiftId: 1, cashier: 'محمد');
      },
    );
  });

  testWidgets('purchase invoice with three lines', (tester) async {
    await shoot(
      tester,
      'purchase',
      (_) => const PurchaseScreen(),
      (container) async {
        final items = await container.read(storeProvider).allItems();
        final c = container.read(purchaseControllerProvider.notifier);
        c.setVendor(const Vendor(
          id: 1,
          name: 'ابن سينا للتوزيع',
          minimumOrder: Money(150000),
        ));
        c.setInvoiceCode('P-218');
        c.addItem(items[0]);
        c.addItem(items[1]);
        c.addItem(items[2]);
        c.update(0, (l) => l.copyWith(packs: 10));
        c.update(
            1,
            (l) => l.copyWith(
                packs: 20,
                pharmacistPrice: Money.parse('17.50'),
                expiryDate: '2027-08-31'));
        c.update(
            2,
            (l) => l.copyWith(
                packs: 12,
                pharmacistPrice: Money.parse('33.00'),
                expiryDate: '2027-11-30'));
      },
    );
  });

  testWidgets('invoices list', (tester) async {
    await shoot(tester, 'invoices', (_) => const InvoicesScreen(), null);
  });

  testWidgets('inventory list', (tester) async {
    await shoot(tester, 'inventory', (_) => const InventoryScreen(), null);
  });

  testWidgets('more placeholder', (tester) async {
    await shoot(
      tester,
      'more',
      (_) => const PlaceholderScreen(
        title: 'المزيد',
        note: 'نواقص الأدوية والصلاحية والأصناف الواقفة\nالموردون والعملاء والورديات والتقارير والباركود',
        active: 4,
      ),
      null,
    );
  });
}
