import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/features/receipt/receipt_pdf.dart';

/// Writes the receipt he hands over, so the page can be looked at rather than
/// trusted.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('writes the receipt pdf for inspection', () async {
    final item = Item(
      id: 1,
      itemCode: '100001',
      name: 'أوجمنتين 1 جم',
      parts: 10,
      salesPrice: Money.parse('87.50'),
      costPrice: Money.parse('62.00'),
      stockPacks: 20,
      expiryDate: '2027-09-30',
    );
    final ticket = PosTicket(
      id: 't1',
      ticketNumber: '4821',
      type: 'cash',
      date: '2026-12-18',
      time: '13:12',
      createdAt: '2026-12-18T13:12:00',
      shiftId: 1,
      cashierName: 'د/محمد وجيه',
      lines: [
        SaleLine.price(id: 'l1', item: item, packs: 2),
        SaleLine.price(id: 'l2', item: item, packs: 0, units: 3),
      ],
      subtotal: Money.parse('201.25'),
      discount: Money.parse('11.25'),
      grandTotal: Money.parse('190.00'),
      paidAmount: Money.parse('200.00'),
      changeAmount: Money.parse('10.00'),
      paymentMethod: 'cash',
      status: 'completed',
    );

    final bytes = await receiptPdf(ticket);
    expect(bytes, isNotEmpty);
    File('/tmp/receipt.pdf').writeAsBytesSync(bytes);
    // ignore: avoid_print
    print('bytes: ${bytes.length}');
  });
}
