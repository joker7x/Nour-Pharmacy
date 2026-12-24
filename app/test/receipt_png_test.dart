import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/features/receipt/receipt_png.dart';

/// The receipt picture is the 80 mm receipt itself: this test draws it at the
/// till-roll width, takes it with toImage the same way the screen does, and
/// writes the PNG out so it can be looked at.
void main() {
  final ticket = PosTicket(
    id: 't1',
    ticketNumber: '12',
    type: 'cash',
    date: '2026-12-18',
    time: '19:20',
    createdAt: '2026-12-18T19:20:00',
    shiftId: 1,
    cashierName: 'محمد',
    lines: [
      SaleLine(
        id: 'l1',
        itemId: 1,
        name: 'أوجمنتين 1 جم',
        itemCode: '100001',
        parts: 10,
        packs: 2,
        units: 3,
        salesPrice: Money.parse('87.50'),
        unitPrice: Money.parse('8.75'),
        discountBasisPoints: 0,
        subtotal: Money.parse('201.25'),
        discount: Money.zero,
        lineTotal: Money.parse('201.25'),
        expiryDate: '2027-09-30',
        costPrice: Money.parse('62.00'),
      ),
      SaleLine(
        id: 'l2',
        itemId: 2,
        name: 'فولتارين إيمولجيل',
        itemCode: '100003',
        parts: 1,
        packs: 1,
        units: 0,
        salesPrice: Money.parse('46.00'),
        unitPrice: Money.parse('46.00'),
        discountBasisPoints: 0,
        subtotal: Money.parse('46.00'),
        discount: Money.zero,
        lineTotal: Money.parse('46.00'),
        expiryDate: '2027-01-31',
        costPrice: Money.parse('33.00'),
      ),
    ],
    subtotal: Money.parse('247.25'),
    discount: Money.zero,
    grandTotal: Money.parse('247.25'),
    paidAmount: Money.parse('250.00'),
    changeAmount: Money.parse('2.75'),
    paymentMethod: 'cash',
    status: 'completed',
    customerName: 'أم محمد',
  );

  Future<void> loadFonts() async {
    final loader = FontLoader('IBM Plex Sans Arabic');
    for (final file in const [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ]) {
      final bytes = File(file).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  testWidgets('the receipt picture is drawn at the till roll width',
      (tester) async {
    await loadFonts();
    final key = GlobalKey();
    tester.view.physicalSize = const Size(302 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: RepaintBoundary(
            key: key,
            child: ReceiptSheet(
                ticket: ticket,
                pharmacy: 'صيدلية النور',
                phone: '0100 123 4567'),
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
      image = await boundary.toImage(pixelRatio: 3);
      data = await image!.toByteData(format: ui.ImageByteFormat.png);
      image!.dispose();
    });
    expect(data, isNotNull);
    final file = File('/tmp/receipt-sheet.png')
      ..writeAsBytesSync(data!.buffer.asUint8List());
    expect(file.lengthSync(), greaterThan(2000));

    // The date reads dd/mm, never ISO.
    expect(receiptDate('2026-12-18'), '18/12/2026');
    expect(receiptQty(ticket.lines.first), '2 علبة + 3 شريط');
  });
}
