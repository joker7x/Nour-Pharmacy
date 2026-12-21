import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/invoice_filter.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/invoices/invoices_screen.dart';
import 'package:pharmacy_app/features/purchase/purchase_archive_screen.dart';
import 'package:pharmacy_app/features/purchase/purchase_invoice_sheet.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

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

void main() {
  final file = File('assets/pharmafly-history-v2.tsv.gz');
  late MemoryPharmacyStore store;

  setUpAll(() async {
    await loadFonts();
    Directory('screens').createSync(recursive: true);
  });

  Future<ProviderContainer> mount(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(frame(child, container));
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('his imported invoices, and the filter narrowing them',
      (tester) async {
    if (!file.existsSync()) {
      markTestSkipped('the export is not on this box');
      return;
    }
    store = MemoryPharmacyStore(items: const [], vendors: const []);
    final text = utf8.decode(
        gzip.decode(file.openSync().readSync(file.lengthSync())));
    const size = 65536;
    Stream<String> chunks() async* {
      for (var i = 0; i < text.length; i += size) {
        yield text.substring(i, i + size > text.length ? text.length : i + size);
      }
    }

    final result =
        await PharmaFlyImporter(store: store, items: const []).run(chunks());
    expect(result.tickets, 49250);

    // The screen as he opens it: no filter at all, his whole history.
    await mount(tester, const InvoicesScreen());
    expect(find.textContaining('49,250'), findsOneWidget,
        reason: 'the header counts every invoice he imported');
    expect(find.textContaining('6,120,524.90'), findsOneWidget);
    expect(find.textContaining('فاتورة رقم'), findsWidgets);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screens/history-invoices-all.png'));

    final filter = InvoiceFilter(
      period: InvoicePeriod.custom,
      from: DateTime(2026, 11, 16),
      to: DateTime(2026, 11, 22),
    );
    await mount(tester, InvoicesScreen(initialFilter: filter));
    expect(find.textContaining('فاتورة رقم'), findsWidgets);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screens/history-invoices.png'));

    await tester.tap(find.textContaining('فلتر').first);
    await tester.pumpAndSettle();
    // The number he is looking for, typed into the filter.
    await tester.enterText(
        find.ancestor(
            of: find.text('اكتب رقم الفاتورة أو اسم الصنف'),
            matching: find.byType(TextField)),
        '49244');
    await tester.pumpAndSettle();
    await tester.tap(find.text('تم'));
    await tester.pumpAndSettle();
    expect(find.text('فاتورة رقم 49244'), findsOneWidget);
    expect(find.text('فاتورة رقم 49245'), findsNothing);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screens/history-invoices-filtered.png'));
  }, timeout: const Timeout(Duration(minutes: 5)));

  testWidgets('a supplier invoice opens on its lines', (tester) async {
    if (!file.existsSync()) {
      markTestSkipped('the export is not on this box');
      return;
    }
    final invoices = await store.purchasesBetween('2024-01-01', '2026-12-31');
    final withLines = invoices.firstWhere((i) => i.lines.length > 3);
    await mount(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showPurchaseInvoice(context, withLines),
              child: const Text('افتح'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screens/history-purchase-lines.png'));
  }, timeout: const Timeout(Duration(minutes: 5)));

  testWidgets('the purchase archive with his suppliers', (tester) async {
    if (!file.existsSync()) {
      markTestSkipped('the export is not on this box');
      return;
    }
    await mount(tester, const PurchaseArchiveScreen());
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screens/history-purchases.png'));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
