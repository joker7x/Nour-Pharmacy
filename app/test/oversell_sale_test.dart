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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  testWidgets('a sale past the shelf goes through and says so',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final store = MemoryPharmacyStore(items: [
      Item(
        id: 1,
        itemCode: '6224000437435',
        name: 'أوجمنتين 1 جم',
        parts: 10,
        salesPrice: Money.parse('87.50'),
        costPrice: Money.parse('62.00'),
        stockPacks: 1,
        minStockAlert: 1,
        expiryDate: '2027-09-30',
      ),
    ]);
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
    expect(hit, findsWidgets);
    await tester.tap(hit.first);
    await settle();

    // One box on the shelf, and he sells two.
    final controller = container.read(saleControllerProvider.notifier);
    controller.setQuantity(0, 20);
    await settle();
    final warn = find.text('بعت أكتر من الرصيد');
    print('OVERSELL row=${warn.evaluate().length}');
    expect(warn, findsOneWidget);

    final ticket = await container
        .read(saleControllerProvider.notifier)
        .save(shiftId: 1, cashier: "محمد");
    print('OVERSELL ticket=${ticket?.ticketNumber} '
        'total=${ticket?.grandTotal.plain}');
    expect(ticket, isNotNull);
    final item = await store.itemById(1);
    print('OVERSELL shelf=${item!.stripsOnHand}');
    expect(item.stripsOnHand, lessThan(0));

    final notes = await store.shortageNotesBetween('2000-01-01', '2100-01-01');
    final oversell = notes.where((n) => n.source == 'oversell').toList();
    print('OVERSELL notes=${notes.length} oversell=${oversell.length} '
        'note=${oversell.isEmpty ? '' : oversell.first.note}');
    expect(oversell, hasLength(1));
    expect(oversell.first.note, 'فاتورة #${ticket!.ticketNumber}');
    expect(oversell.first.quantity, 10);
  });
}
