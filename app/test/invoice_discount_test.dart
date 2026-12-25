import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/app.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/sale/sale_controller.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    final bytes = File(file).readAsBytesSync();
    arabic.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await arabic.load();
}

Item _item() => Item(
      id: 1,
      itemCode: '6224000437435',
      name: 'أوجمنتين 1 جم',
      parts: 10,
      salesPrice: Money.parse('87.50'),
      costPrice: Money.parse('62.00'),
      stockPacks: 24,
      minStockAlert: 5,
      expiryDate: '2027-09-30',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('a discount on the whole invoice ties on the ticket', () async {
    final store = MemoryPharmacyStore(items: [_item()]);
    final item = (await store.itemById(1))!;
    final result = await SaveSale(store: store)(
      SaleRequest(
        lines: [
          SaleLineDraft(item: item, packs: 1),
          SaleLineDraft(item: item, packs: 2, discountBasisPoints: 500),
        ],
        shiftId: 1,
        cashierName: 'محمد',
        at: DateTime(2026, 12, 25, 13, 30),
        invoiceDiscount: Money.parse('2.00'),
      ),
    );
    final ticket = result.ticket;
    print('DISCOUNT subtotal=${ticket.subtotal.plain} '
        'discount=${ticket.discount.plain} '
        'grandTotal=${ticket.grandTotal.plain} '
        'paid=${ticket.paidAmount.plain} '
        'change=${ticket.changeAmount.plain}');
    // 3 boxes at 87.50 = 262.50, 5% off the second line = 8.75, 2.00 off the
    // whole invoice.
    expect(ticket.subtotal, Money.parse('262.50'));
    expect(ticket.discount, Money.parse('10.75'));
    expect(ticket.grandTotal, Money.parse('251.75'));
    expect(ticket.paidAmount, Money.parse('251.75'));
    expect(ticket.changeAmount, Money.zero);
    final stored = await store.ticketById(ticket.id);
    expect(stored!.grandTotal, Money.parse('251.75'));
  });

  test('a discount bigger than the invoice is refused', () async {
    final store = MemoryPharmacyStore(items: [_item()]);
    final item = (await store.itemById(1))!;
    await expectLater(
      SaveSale(store: store)(SaleRequest(
        lines: [SaleLineDraft(item: item, packs: 1)],
        shiftId: 1,
        cashierName: 'محمد',
        at: DateTime(2026, 12, 25, 13, 30),
        invoiceDiscount: Money.parse('90.00'),
      )),
      throwsArgumentError,
    );
    expect((await store.ticketsBetween('2000-01-01', '2100-01-01')).length, 0);
  });

  testWidgets('the cart asks for the amount and shows the lower total',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final store = MemoryPharmacyStore(items: [_item()]);
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    Future<void> settle({int rounds = 6}) async {
      for (var i = 0; i < rounds; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 40));
      }
    }

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(kPalette),
        routerConfig: buildRouter(initial: '/sale'),
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    ));
    await settle();

    await tester.enterText(find.byType(TextField).first, 'أوجمنتين');
    await settle();
    final hit = find.text('أوجمنتين 1 جم');
    print('INV DISCOUNT hits=${hit.evaluate().length}');
    expect(hit, findsWidgets);
    await tester.tap(hit.first);
    await settle();

    final entry = find.text('خصم على الفاتورة');
    print('INV DISCOUNT entry=${entry.evaluate().length}');
    expect(entry, findsOneWidget);
    await tester.tap(entry);
    await settle();

    final field = find.byType(TextField);
    await tester.enterText(field.last, '2');
    await settle();
    final confirm = find.text('خصم 2.00');
    print('INV DISCOUNT confirm=${confirm.evaluate().length}');
    expect(confirm, findsOneWidget);
    await tester.tap(confirm);
    await settle();

    final state = container.read(saleControllerProvider);
    print('INV DISCOUNT state=${state.invoiceDiscount.plain} '
        'subtotal=${state.quote.subtotal.plain} '
        'total=${state.grandTotal.plain}');
    expect(state.invoiceDiscount, Money.parse('2.00'));
    expect(state.grandTotal, state.quote.subtotal - Money.parse('2.00'));
    expect(find.text('خصم على الفاتورة'), findsWidgets);
    expect(find.text('الخصم'), findsNothing,
        reason: 'the invoice discount is not printed twice');
    expect(find.text(state.grandTotal.grouped), findsWidgets);
  });
}
