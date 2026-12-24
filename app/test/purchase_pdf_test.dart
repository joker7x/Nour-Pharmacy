import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/features/purchase/purchase_pdf.dart';

/// The supplier's invoice as paper, written out so the page can be looked at
/// rather than trusted.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('writes the purchase invoice pdf for inspection', () async {
    final line = PurchaseLine.price(
      id: 'l1',
      item: Item(
        id: 1,
        itemCode: '100001',
        name: 'أوجمنتين 1 جم',
        parts: 10,
        salesPrice: Money.parse('87.50'),
        costPrice: Money.parse('62.00'),
        stockPacks: 20,
        expiryDate: '2027-09-30',
      ),
      packs: 10,
      costPrice: Money.parse('62.00'),
    );
    final invoice = PurchaseInvoice(
      id: 'p1',
      invoiceCode: '87774',
      vendorId: 1,
      vendorName: 'ابن سينا للتوزيع',
      invoiceDate: '2026-12-18',
      time: '11:20',
      lines: [line],
      subtotal: line.lineTotal,
      taxTotal: Money.zero,
      discountTotal: Money.parse('50.00'),
      grandTotal: Money(line.lineTotal.piasters - 5000),
      status: 'received',
    );

    final bytes = await purchasePdf(invoice);
    expect(bytes, isNotEmpty);
    File('/tmp/purchase.pdf').writeAsBytesSync(bytes);
  });
}
