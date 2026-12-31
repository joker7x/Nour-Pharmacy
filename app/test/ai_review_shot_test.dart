import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/purchase/ai/invoice_review_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';
import 'package:pharmacy_app/widgets/common.dart';

Future<void> _fonts() async {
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
    final bytes = icons.readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

Item _item(int id, String name, String ar, double sales) => Item(
      id: id,
      itemCode: 'C$id',
      name: name,
      nameAr: ar,
      barcodes: ['62210481000$id'],
      parts: 20,
      salesPrice: Money((sales * 100).round()),
      costPrice: Money((sales * 60).round()),
      stockPacks: 10,
      stockUnits: 0,
      minStockAlert: 2,
      hidden: false,
      updatedAt: '2026-12-31T00:00:00Z',
      rev: 1,
    );

final _vendor = Vendor(
  id: 1,
  name: 'ابن سينا',
  shortname: 'ابن سينا',
  telephone: '',
  type: 'supplier',
  tradeDiscountBasisPoints: 0,
  extraDiscountBasisPoints: 0,
  active: true,
  minimumOrder: Money.zero,
  paymentTermsDays: 0,
);

InvoiceDraft _draft() => InvoiceDraft(
      vendorId: '1',
      vendorName: 'ابن سينا',
      supplierSaid: 'ابن سينا',
      lines: [
        DraftLine(
          id: 'line-0',
          said: 'أوجمنتين 1 جم',
          itemId: '10',
          itemName: 'AUGMENTIN 1GM 16TAB',
          itemNameAr: 'أوجمنتين 1 جم',
          packs: 10,
          discountBasisPoints: 1500,
          expiry: '06-28',
          publicPrice: const Money(10235),
          state: LineState.matched,
          candidates: const [
            DraftCandidate(itemId: '10', name: 'AUGMENTIN', by: 'barcode'),
          ],
        ),
        DraftLine(
          id: 'line-1',
          said: 'بنادول اكسترا',
          itemId: '11',
          itemName: 'PANADOL EXTRA 20TAB',
          itemNameAr: 'بنادول اكسترا',
          packs: 5,
          expiry: '09-27',
          publicPrice: const Money(4200),
          state: LineState.matched,
          candidates: const [
            DraftCandidate(itemId: '11', name: 'PANADOL', by: 'name'),
          ],
        ),
        const DraftLine(
          id: 'line-2',
          said: 'سيفوتاكس 1 جم',
          packs: 3,
          discountBasisPoints: 1000,
          expiry: '06-28',
          publicPrice: Money(6500),
          candidates: [
            DraftCandidate(
                itemId: '12',
                name: 'CEFOTAX 1GM VIAL',
                nameAr: 'سيفوتاكس 1 جم',
                sales: Money(5500),
                cost: Money(4500),
                score: 0.9,
                by: 'name'),
            DraftCandidate(
                itemId: '13',
                name: 'CEFOTAX 500MG VIAL',
                nameAr: 'سيفوتاكس 500 مجم',
                sales: Money(3800),
                cost: Money(3100),
                score: 0.86,
                by: 'fuzzy'),
          ],
        ),
        DraftLine(
          id: 'line-3',
          said: 'فولتارين 50 مجم',
          itemId: '14',
          itemName: 'VOLTAREN 50MG 20TAB',
          itemNameAr: 'فولتارين 50 مجم',
          packs: 2,
          discountBasisPoints: 1000,
          expiry: '03-28',
          publicPrice: const Money(8000),
          state: LineState.matched,
          candidates: const [
            DraftCandidate(itemId: '14', name: 'VOLTAREN', by: 'barcode'),
          ],
        ),
      ],
    );

Widget _app(Widget child, {PharmacyStore? store}) => ProviderScope(
      overrides: [
        storeProvider.overrideWithValue(store ??
            MemoryPharmacyStore(
              items: [
                _item(10, 'AUGMENTIN 1GM 16TAB', 'أوجمنتين 1 جم', 102.35),
                _item(11, 'PANADOL EXTRA 20TAB', 'بنادول اكسترا', 42),
                _item(12, 'CEFOTAX 1GM VIAL', 'سيفوتاكس 1 جم', 55),
                _item(13, 'CEFOTAX 500MG VIAL', 'سيفوتاكس 500 مجم', 38),
                _item(14, 'VOLTAREN 50MG 20TAB', 'فولتارين 50 مجم', 80),
              ],
              vendors: [_vendor],
            )),
      ],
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
  setUpAll(_fonts);

  testWidgets('the invoice while the assistant writes the first line',
      (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(AiInvoiceReviewScreen(draft: _draft())));
    await tester.pumpAndSettle();
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('design/ai-review.png'));
  });

  testWidgets('nothing is in the total and nothing can be saved before he says so',
      (tester) async {
    await tester.pumpWidget(_app(AiInvoiceReviewScreen(draft: _draft())));
    await tester.pumpAndSettle();
    expect(find.text('بيكتب دلوقتي'), findsOneWidget);
    expect(find.text('فهمت السطر كده:'), findsOneWidget);
    // The line being written is the first one, and it is not in the number.
    final total = tester.widgetList<MoneyText>(find.byType(MoneyText)).first;
    expect(total.money, Money.zero);
    // Nothing on this screen shows money that is not in the total: a line he
    // has not written has no price, or the screen says two things at once.
    final shown = tester
        .widgetList<MoneyText>(find.byType(MoneyText))
        .map((text) => text.money)
        .toList();
    expect(shown.every((money) => money.isZero), isTrue,
        reason: 'money on screen while the total is zero: $shown');
    expect(find.widgetWithText(FilledButton, 'حفظ في المخزون'), findsNothing);
    expect(find.textContaining('مش داخل الإجمالي'), findsOneWidget);
  });

  testWidgets('«اكتب السطر» puts the line in the total and moves to the next one',
      (tester) async {
    await tester.pumpWidget(_app(AiInvoiceReviewScreen(draft: _draft())));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'اكتب السطر'));
    await tester.pumpAndSettle();
    // 102.35 less 15% is 87.00 a box, ten boxes: 870.00, and nothing else yet.
    final totals = tester
        .widgetList<MoneyText>(find.byType(MoneyText))
        .map((text) => text.money)
        .toList();
    expect(totals.contains(const Money(87000)), isTrue,
        reason: 'the written line is in the total: ${totals.join(", ")}');
    expect(find.textContaining('سطر مكتوبة'), findsOneWidget,
        reason: 'one line is written, and the strip says so');
    // Now exactly one money figure is on the screen, and it is the one in the
    // total: the line he wrote.
    final after = tester
        .widgetList<MoneyText>(find.byType(MoneyText))
        .map((text) => text.money)
        .where((money) => !money.isZero)
        .toList();
    expect(after, [const Money(87000)]);
  });

  testWidgets('a line with no item asks him to pick one before it can be written',
      (tester) async {
    await tester.pumpWidget(_app(AiInvoiceReviewScreen(draft: _draft())));
    await tester.pumpAndSettle();
    // Write the first two lines to reach the one the reading was not sure of.
    await tester.tap(find.widgetWithText(FilledButton, 'اكتب السطر'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'اكتب السطر'));
    await tester.pumpAndSettle();
    expect(find.text('اختار الصنف'), findsOneWidget);
    await tester.tap(find.text('اختار الصنف'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('سيفوتاكس 1 جم').last);
    await tester.pumpAndSettle();
    // 55.00 less the 10% he said, three boxes: 148.50, and the line is now
    // resolvable — but still not written until he presses.
    expect(find.text('اختار الصنف'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'اكتب السطر'));
    await tester.pumpAndSettle();
    final totals = tester
        .widgetList<MoneyText>(find.byType(MoneyText))
        .map((text) => text.money)
        .toList();
    expect(totals.contains(const Money(122850)), isTrue,
        reason: '870.00 + 210.00 + 148.50 written: ${totals.join(", ")}');
  });
}
