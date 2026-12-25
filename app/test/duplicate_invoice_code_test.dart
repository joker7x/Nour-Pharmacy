import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/invoice_codes.dart';

PurchaseInvoice _invoice(String id, String code, String vendor, int vendorId) =>
    PurchaseInvoice(
      id: id,
      invoiceCode: code,
      vendorId: vendorId,
      vendorName: vendor,
      invoiceDate: '2026-12-20',
      time: '10:00',
      lines: const [],
      subtotal: Money.parse('100.00'),
      taxTotal: Money.zero,
      discountTotal: Money.zero,
      grandTotal: Money.parse('100.00'),
      status: 'confirmed',
    );

void main() {
  test('the same supplier number is found, and its own invoice is skipped',
      () async {
    final store = MemoryPharmacyStore();
    await store.savePurchase(_invoice('p1', '4471', 'ابن سينا', 1));
    await store.savePurchase(_invoice('p2', '4472', 'النهدي', 2));

    final hit = await invoiceWithCode(store, '4471');
    print('DUP hit=${hit?.vendorName} ${hit?.id}');
    expect(hit?.id, 'p1');

    final own = await invoiceWithCode(store, '4471', exceptId: 'p1');
    print('DUP own=${own?.id}');
    expect(own, isNull);

    final free = await invoiceWithCode(store, '9999');
    print('DUP free=${free?.id}');
    expect(free, isNull);

    final blank = await invoiceWithCode(store, '  ');
    expect(blank, isNull);
  });
}
