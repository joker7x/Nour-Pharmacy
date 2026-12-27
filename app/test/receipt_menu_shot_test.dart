import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/receipt/receipt_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// The receipt with the menu on it, drawn at 392 wide and 850 tall with the
/// real Arabic and icon fonts, so the picture he looks at is the screen the
/// phone draws. Run with `--dart-define=receiptMenu=true`.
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

SaleLine line(String id, int itemId, String name, String price, int packs) {
  final unit = Money.parse(price);
  final total = unit.times(packs);
  return SaleLine(
    id: id,
    itemId: itemId,
    name: name,
    itemCode: '62240000000$itemId',
    parts: 10,
    packs: packs,
    units: 0,
    salesPrice: unit,
    unitPrice: Money.zero,
    subtotal: total,
    discountBasisPoints: 0,
    discount: Money.zero,
    lineTotal: total,
    expiryDate: '2027-09-30',
    costPrice: Money.parse('62.00'),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadFonts();
    Directory('screens').createSync(recursive: true);
  });

  testWidgets('the receipt, with the menu in its header', (tester) async {
    tester.view.physicalSize = const Size(kWidth * 2, kHeight * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final lines = [
      line('L1', 1, 'سولفانين قطرة', '84.55', 2),
      line('L2', 2, 'لوبيرول 250 مجم', '90.61', 2),
    ];
    final total = lines.fold<Money>(Money.zero, (a, l) => a + l.lineTotal);
    final ticket = PosTicket(
      id: 'T-1',
      ticketNumber: '1328',
      type: 'sale',
      date: '2026-12-24',
      time: '20:00',
      createdAt: '2026-12-24 20:00',
      shiftId: 1,
      cashierName: 'محمد',
      lines: lines,
      subtotal: total,
      discount: Money.zero,
      grandTotal: total,
      paidAmount: total,
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
    );

    final store = MemoryPharmacyStore();
    await store.setAppSetting('shop_name', 'صيدلية تجريبية');
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(frame(ReceiptScreen(ticket: ticket), container));
    await tester.pumpAndSettle();

    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screens/receipt-menu.png'));

    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await tester.pumpAndSettle();

    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screens/receipt-menu-sheet.png'));
  });
}
