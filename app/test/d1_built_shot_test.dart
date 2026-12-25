import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/invoices/invoices_screen.dart';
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

Item item(int id, String name, String price, int parts) => Item(
      id: id,
      itemCode: '1000$id',
      name: name,
      parts: parts,
      salesPrice: Money.parse(price),
      costPrice: Money.parse('20.00'),
      stockPacks: 10,
    );

PosTicket sale(String id, String number, List<SaleLine> lines, String total,
        {String paid = '', String change = ''}) =>
    PosTicket(
      id: id,
      ticketNumber: number,
      type: 'cash',
      date: todayKey(DateTime.now()),
      time: '18:55',
      createdAt: todayKey(DateTime.now()),
      shiftId: 3,
      cashierName: 'محمد',
      lines: lines,
      subtotal: Money.parse(total),
      discount: Money.zero,
      grandTotal: Money.parse(total),
      paidAmount: Money.parse(paid.isEmpty ? total : paid),
      changeAmount: Money.parse(change.isEmpty ? '0.00' : change),
      paymentMethod: 'cash',
      status: 'completed',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  testWidgets('D1 as built', (tester) async {
    final a = item(1, 'كولشيسين 500مكجم 100 قرص', '46.00', 10);
    final b = item(2, 'فولتارين إيمولجيل', '34.00', 1);
    final c = item(3, 'أوجمنتين 1 جم', '87.50', 10);
    final store = MemoryPharmacyStore(items: [a, b, c]);
    await store.insertTicketIfAbsent(sale('t1', '49251', [
      SaleLine.price(id: 'l1', item: a, packs: 1),
      SaleLine.price(id: 'l2', item: b, packs: 1),
      SaleLine.price(id: 'l3', item: c, packs: 0, units: 2),
    ], '97.50',
        paid: '100.00', change: '2.50'));
    for (var i = 0; i < 39; i++) {
      await store.insertTicketIfAbsent(sale('old$i', '${49250 - i}', [
        SaleLine.price(id: 'lo$i', item: a, packs: 1),
      ], '46.00'));
    }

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
            child: InvoicesScreen(),
          ),
        ),
      ),
    ));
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
    final out = Directory('/downloads/proof/design')
      ..createSync(recursive: true);
    File('${out.path}/D1-built.png')
        .writeAsBytesSync(data!.buffer.asUint8List());
    print('WROTE D1-built.png');
  });
}
