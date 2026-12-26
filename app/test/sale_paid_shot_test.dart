import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/sale/sale_controller.dart';
import 'package:pharmacy_app/features/sale/sale_screen.dart';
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
  final icons = File(
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
    await loader.load();
  }
}

Item pill() => Item(
      id: 1,
      itemCode: '100001',
      name: 'أوجمنتين 1 جم',
      parts: 10,
      salesPrice: Money.parse('87.50'),
      costPrice: Money.parse('62.00'),
      stockPacks: 24,
      expiryDate: '2027-09-30',
    );

void main() {
  setUpAll(loadFonts);

  testWidgets('the sale screen with the small المدفوع button', (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final store = MemoryPharmacyStore(items: [pill()]);
    final c =
        ProviderContainer(overrides: [storeProvider.overrideWithValue(store)]);
    addTearDown(c.dispose);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(kPalette),
          home: const Directionality(
              textDirection: TextDirection.rtl, child: SaleScreen()),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    c.read(saleControllerProvider.notifier).scan(pill());
    await tester.pumpAndSettle();
    // Typed an amount, so the button and the change both show.
    await tester.tap(find.text('المدفوع'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.descendant(
            of: find.byType(AlertDialog), matching: find.byType(TextField)),
        '100');
    await tester.pumpAndSettle();
    await tester.tap(find.text('تمام'));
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
    Directory('/downloads/proof/design').createSync(recursive: true);
    File('/downloads/proof/design/sale-paid.png')
        .writeAsBytesSync(data!.buffer.asUint8List());
    print('WROTE sale-paid.png');
  });
}
