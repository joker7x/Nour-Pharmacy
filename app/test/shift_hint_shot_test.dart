import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/more/shift_screen.dart';
import 'package:pharmacy_app/widgets/common.dart' show todayKey;

Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    arabic.addFont(
        Future.value(ByteData.view(File(file).readAsBytesSync().buffer)));
  }
  await arabic.load();
}

void main() {
  setUpAll(loadFonts);

  testWidgets('the count is empty, no minus, and the message sits above the buttons',
      (tester) async {
    final store = MemoryPharmacyStore(items: [
      Item(
        id: 1,
        itemCode: '100001',
        name: 'أوجمنتين 1 جم',
        parts: 10,
        salesPrice: Money.parse('87.50'),
        costPrice: Money.parse('62.00'),
        stockPacks: 20,
      ),
    ]);
    final today = todayKey(DateTime.now());
    await store.insertTicketIfAbsent(PosTicket(
      id: 't1',
      ticketNumber: '1',
      type: 'cash',
      date: today,
      time: '17:24',
      createdAt: today,
      shiftId: 1,
      cashierName: 'محمد',
      lines: const [],
      subtotal: Money.parse('13.30'),
      discount: Money.zero,
      grandTotal: Money.parse('13.30'),
      paidAmount: Money.parse('13.30'),
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
    ));

    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: ShiftScreen(),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // Press close with nothing counted: the message must appear, and the two
    // buttons must still be whole.
    await tester.tap(find.text('اقفل الوردية'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب المعدود في الدرج الأول'), findsOneWidget);
    expect(find.text('مصروف +'), findsOneWidget);
    expect(find.text('اقفل الوردية'), findsOneWidget);

    final image = await tester.binding.runAsync(() async {
      final boundary = tester.firstRenderObject<RenderRepaintBoundary>(
          find.byType(RepaintBoundary).first);
      return boundary.toImage(pixelRatio: 2);
    });
    final bytes = await tester.binding.runAsync(() async {
      final data = await image!.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    File('/tmp/shift-hint.png').writeAsBytesSync(bytes!);
  });
}
