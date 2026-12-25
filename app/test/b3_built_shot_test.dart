import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/more/shift_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';
import 'package:pharmacy_app/widgets/common.dart' show todayKey;

Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    arabic.addFont(Future.value(
        ByteData.view(File(file).readAsBytesSync().buffer)));
  }
  await arabic.load();
  final root =
      Platform.environment['FLUTTER_ROOT'] ?? '/downloads/toolchain/flutter';
  final icons =
      File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
    await loader.load();
  }
}

final item = Item(
  id: 1,
  itemCode: '100001',
  name: 'أوجمنتين 1 جم',
  parts: 10,
  salesPrice: Money.parse('87.50'),
  costPrice: Money.parse('62.00'),
  stockPacks: 20,
);

PosTicket ticket(String n, String time, String total, {String type = 'cash'}) =>
    PosTicket(
      id: 't$n',
      ticketNumber: n,
      type: type,
      date: todayKey(DateTime.now()),
      time: time,
      createdAt: todayKey(DateTime.now()),
      shiftId: 3,
      cashierName: 'محمد',
      lines: [SaleLine.price(id: 'l$n', item: item, packs: 1)],
      subtotal: Money.parse(total),
      discount: Money.zero,
      grandTotal: Money.parse(type == 'return' ? '-$total' : total),
      paidAmount: Money.parse(total),
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  testWidgets('B3 as built', (tester) async {
    final store = MemoryPharmacyStore(items: [item]);
    final today = todayKey(DateTime.now());
    final yesterday = todayKey(DateTime.now().subtract(const Duration(days: 1)));
    await store.insertShiftIfAbsent(Shift(
      id: 'shift-$yesterday',
      number: 2,
      date: yesterday,
      openedAt: yesterday,
      closedAt: '22:00',
      cashierName: 'محمد',
      sales: Money.zero,
      returns: Money.zero,
      expenses: Money.zero,
      expected: Money.parse('500.00'),
      counted: Money.parse('500.00'),
      opening: Money.zero,
    ));
    for (final t in [
      ticket('49248', '10:12', '173.00'),
      ticket('49249', '11:40', '2480.00'),
      ticket('49250', '13:05', '2467.00'),
      ticket('49251', '18:55', '123.50'),
      ticket('49244', '19:30', '485.51', type: 'return'),
    ]) {
      await store.insertTicketIfAbsent(t);
    }
    await store.insertExpenseIfAbsent(Expense(
      id: 'e1',
      date: today,
      time: '14:20',
      amount: Money.parse('1200.00'),
      kind: 'كهربا',
    ));

    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    final key = GlobalKey();

    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(kPalette),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: ShiftScreen(),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, '4,000.00');
    await tester.pumpAndSettle();

    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    ui.Image? image;
    ByteData? data;
    await tester.runAsync(() async {
      image = await boundary.toImage(pixelRatio: 2);
      data = await image!.toByteData(format: ui.ImageByteFormat.png);
      image!.dispose();
    });
    final out = Directory('/downloads/proof/design')..createSync(recursive: true);
    File('${out.path}/B3-built.png')
      ..writeAsBytesSync(data!.buffer.asUint8List());
    print('WROTE B3-built.png');
  });
}
