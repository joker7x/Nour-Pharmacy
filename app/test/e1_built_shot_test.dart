import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/inventory/inventory_screen.dart';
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

Item make(int id, String name, String price, int packs, int min,
        {String? company, String? shelf, String expiry = '2027-09-30'}) =>
    Item(
      id: id,
      itemCode: '622400000$id',
      name: name,
      company: company,
      parts: 10,
      salesPrice: Money.parse(price),
      costPrice: Money.parse('30.00'),
      stockPacks: packs,
      minStockAlert: min,
      shelfLocation: shelf,
      expiryDate: expiry,
      barcodes: ['622400000$id'],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  testWidgets('E1 as built', (tester) async {
    final store = MemoryPharmacyStore(items: [
      make(1, 'كولشيسين 500مكجم 100 قرص', '46.00', 1, 10,
          company: 'النيل', shelf: 'B3', expiry: '2026-12-31'),
      make(2, 'فولتارين إيمولجيل', '34.00', 3, 6, company: 'نوفارتس', shelf: 'A1'),
      make(3, 'أوجمنتين 1 جم', '87.50', 5, 8,
          company: 'جلاكسو', shelf: 'C2', expiry: '2027-01-31'),
      make(4, 'أموكسيل 500 مجم', '62.00', 24, 6, company: 'ممفيس', shelf: 'A2'),
      make(5, 'كتافلام 50 مجم', '12.50', 31, 6, company: 'نوفارتس', shelf: 'D1'),
      make(6, 'سيتال 500 مجم', '9.00', 58, 6, company: 'سيديكو', shelf: 'D2'),
      make(7, 'فولتارين كريم', '46.00', 64, 6, company: 'نوفارتس', shelf: 'A1'),
    ]);

    // A real sale marks the items as touched, which is what makes a low
    // shelf a shortage rather than an untouched zero.
    final shelf = await store.allItems();
    await SaveSale(store: store)(SaleRequest(
      lines: [
        for (final item in shelf.where((i) => i.id <= 3))
          SaleLineDraft(item: item, packs: 1),
      ],
      shiftId: 1,
      cashierName: 'محمد',
      at: DateTime(2026, 12, 25, 10, 0),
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
            child: InventoryScreen(),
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
    File('${out.path}/E1-built.png')
        .writeAsBytesSync(data!.buffer.asUint8List());
    print('WROTE E1-built.png');
  });
}
