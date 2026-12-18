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
import 'package:pharmacy_app/features/inventory/item_edit_screen.dart';
import 'package:pharmacy_app/features/inventory/item_screen.dart';
import 'package:pharmacy_app/features/invoices/invoices_screen.dart';
import 'package:pharmacy_app/features/more/barcode_screen.dart';
import 'package:pharmacy_app/features/more/customers_screen.dart';
import 'package:pharmacy_app/features/more/dead_screen.dart';
import 'package:pharmacy_app/features/more/expiry_screen.dart';
import 'package:pharmacy_app/features/more/more_screen.dart';
import 'package:pharmacy_app/features/more/reports_screen.dart';
import 'package:pharmacy_app/features/more/shift_screen.dart';
import 'package:pharmacy_app/features/more/shortages_screen.dart';
import 'package:pharmacy_app/features/more/suppliers_screen.dart';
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

  // The icon font that ships with the SDK: without it every icon draws as an
  // empty box and the shot proves nothing about the screen.
  final root = Platform.environment['FLUTTER_ROOT'] ??
      '/downloads/toolchain/flutter';
  final icons = File('$root/bin/cache/artifacts/material_fonts/'
      'MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final iconLoader = FontLoader('MaterialIcons');
    iconLoader.addFont(
        Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
    await iconLoader.load();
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
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: child,
      ),
    ),
  );
}


/// A day of trading in the store, so the screens that read history show
/// something: two tickets today with named customers, one older ticket that
/// leaves two items sitting on the shelf.
Future<void> seedHistory(ProviderContainer container) async {
  final store = container.read(storeProvider) as MemoryPharmacyStore;
  final items = await store.allItems();
  final now = DateTime.now();
  String key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  PosTicket ticket({
    required String id,
    required String time,
    required DateTime date,
    required List<SaleLine> lines,
    String? name,
    String? phone,
  }) {
    final subtotal = lines.fold(
        Money.zero, (Money sum, SaleLine line) => sum + line.lineTotal);
    return PosTicket(
      id: id,
      ticketNumber: id,
      type: 'cash',
      date: key(date),
      time: time,
      createdAt: key(date),
      shiftId: 1,
      cashierName: 'محمد',
      lines: lines,
      subtotal: subtotal,
      discount: Money.zero,
      grandTotal: subtotal,
      paidAmount: subtotal,
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
      customerName: name,
      customerPhone: phone,
    );
  }

  await store.insertTicketIfAbsent(ticket(
    id: '1',
    time: '14:01',
    date: now,
    name: 'أحمد سعيد',
    phone: '0100 123 4567',
    lines: [
      SaleLine.price(id: '1a', item: items[0], packs: 2),
      SaleLine.price(id: '1b', item: items[3], packs: 1),
    ],
  ));
  await store.insertTicketIfAbsent(ticket(
    id: '2',
    time: '16:20',
    date: now,
    name: 'منى فتحي',
    phone: '0111 884 2019',
    lines: [SaleLine.price(id: '2a', item: items[3], packs: 3)],
  ));
  await store.insertTicketIfAbsent(ticket(
    id: '3',
    time: '11:05',
    date: now.subtract(const Duration(days: 100)),
    name: 'كريم عبد الله',
    phone: '0122 771 5540',
    lines: [SaleLine.price(id: '3a', item: items[0], packs: 1)],
  ));
  // Two regulars saved by hand, so العملاء shows a record a ticket did not
  // have to create.
  await store.upsertCustomer(Customer(
    id: 1,
    name: 'أحمد سعيد',
    phone: '0100 123 4567',
    note: 'بياخد الدوا الشهري',
    createdAt: key(now.subtract(const Duration(days: 140))),
  ));
  await store.upsertCustomer(Customer(
    id: 2,
    name: 'منى فتحي',
    phone: '0111 884 2019',
    note: 'حساسية من البنسلين',
    createdAt: key(now.subtract(const Duration(days: 60))),
  ));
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

  // The receipt carries the clock, so a pixel golden would fail every minute.
  // It is checked for what it must show instead, and photographed by hand.
  testWidgets('receipt after a saved sale', (tester) async {
    tester.view.physicalSize = const Size(kWidth * 2, kHeight * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final store = designStore();
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    final items = await container.read(storeProvider).allItems();
    final c = container.read(saleControllerProvider.notifier);
    c.addItem(items[0], packs: 2);
    c.addItem(items[1]);
    final ticket = await c.save(shiftId: 1, cashier: 'محمد');
    expect(ticket, isNotNull);

    await tester.pumpWidget(
        frame(ReceiptScreen(ticket: ticket!), container));
    await tester.pumpAndSettle();
    expect(find.textContaining('175.00'), findsWidgets);
  });

  testWidgets('item detail', (tester) async {
    await shoot(
      tester,
      'item',
      (container) {
        final store = container.read(storeProvider) as MemoryPharmacyStore;
        return _ItemLoader(store: store);
      },
      (container) async {
        final store = container.read(storeProvider) as MemoryPharmacyStore;
        await store.recordStockMovements([
          const StockMovement(
            id: 'm1',
            itemId: 1,
            refType: 'open',
            refId: 'open',
            packsDelta: 20,
            unitsDelta: 0,
            at: '2026-12-01T09:00:00',
            reason: 'رصيد افتتاحي',
          ),
          const StockMovement(
            id: 'm2',
            itemId: 1,
            refType: 'purchase',
            refId: 'p1',
            packsDelta: 10,
            unitsDelta: 0,
            at: '2026-12-17T11:20:00',
            reason: 'فاتورة مورد 87774',
          ),
          const StockMovement(
            id: 'm3',
            itemId: 1,
            refType: 'sale',
            refId: 's1',
            packsDelta: -4,
            unitsDelta: 0,
            at: '2026-12-17T13:12:00',
            reason: 'فاتورة بيع 4821',
          ),
          const StockMovement(
            id: 'm4',
            itemId: 1,
            refType: 'sale',
            refId: 's2',
            packsDelta: -2,
            unitsDelta: 0,
            at: '2026-12-17T14:01:00',
            reason: 'فاتورة بيع 4824',
          ),
        ]);
      },
    );
  });

  testWidgets('new item form', (tester) async {
    await shoot(tester, 'item-edit', (_) => const ItemEditScreen(), null);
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

  testWidgets('more menu', (tester) async {
    await shoot(tester, 'more', (_) => const MoreScreen(),
        (container) => seedHistory(container));
  });

  testWidgets('shortages', (tester) async {
    await shoot(tester, 'shortages', (_) => const ShortagesScreen(), null);
  });

  testWidgets('expiry', (tester) async {
    await shoot(tester, 'expiry', (_) => const ExpiryScreen(), null);
  });

  testWidgets('dead stock', (tester) async {
    await shoot(tester, 'dead', (_) => const DeadScreen(),
        (container) => seedHistory(container));
  });

  testWidgets('suppliers', (tester) async {
    await shoot(tester, 'suppliers', (_) => const SuppliersScreen(), null);
  });

  testWidgets('customers', (tester) async {
    await shoot(tester, 'customers', (_) => const CustomersScreen(),
        (container) => seedHistory(container));
  });

  testWidgets('reports', (tester) async {
    await shoot(tester, 'reports', (_) => const ReportsScreen(),
        (container) => seedHistory(container));
  });

  testWidgets('shift', (tester) async {
    await shoot(tester, 'shift', (_) => const ShiftScreen(),
        (container) => seedHistory(container));
  });

  testWidgets('barcode label', (tester) async {
    await shoot(tester, 'barcode', (_) => const BarcodeScreen(), null);
  });
}


/// The item page wants an [Item]; the store above is the one the frame was
/// given, so read the first item from it.
class _ItemLoader extends StatefulWidget {
  const _ItemLoader({required this.store});

  final MemoryPharmacyStore store;

  @override
  State<_ItemLoader> createState() => _ItemLoaderState();
}

class _ItemLoaderState extends State<_ItemLoader> {
  Item? _item;

  @override
  void initState() {
    super.initState();
    widget.store.allItems().then((items) {
      if (mounted) setState(() => _item = items.first);
    });
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    if (item == null) return const SizedBox.shrink();
    return ItemScreen(item: item);
  }
}
