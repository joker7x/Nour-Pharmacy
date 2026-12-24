import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  late MemoryPharmacyStore store;
  late SavePurchase savePurchase;

  setUp(() {
    store = MemoryPharmacyStore(items: shelf, vendors: [farmakan]);
    savePurchase = SavePurchase(store: store, clock: () => saleAt);
  });

  PurchaseRequest theMockupInvoice({String? id}) => PurchaseRequest(
        invoiceId: id,
        vendor: farmakan,
        invoiceCode: '87774',
        at: saleAt,
        lines: [
          PurchaseLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 10),
          PurchaseLineDraft(
              item: itemNamed('كتافلام 50 مجم'),
              packs: 20,
              tradeDiscountBasisPoints: 500),
          PurchaseLineDraft(item: itemNamed('فولتارين إيمولجيل'), packs: 12),
          PurchaseLineDraft(item: itemNamed('سيتال 500 مجم'), packs: 30),
        ],
      );

  test('totals the mockup invoice: 1,613.60 over 72 boxes', () async {
    final result = await savePurchase(theMockupInvoice());
    final invoice = result.invoice;

    expect(invoice.lines[0].lineTotal, Money.parse('620.00'));
    expect(invoice.lines[1].lineTotal, Money.parse('330.60'));
    expect(invoice.lines[2].lineTotal, Money.parse('408.00'));
    expect(invoice.lines[3].lineTotal, Money.parse('255.00'));
    expect(invoice.grandTotal, Money.parse('1613.60'));
    expect(invoice.grandTotal.grouped, '1,613.60');
    expect(invoice.boxes, 72);
    expect(invoice.publicTotal, Money.parse('2282.00'));
    expect(invoice.grandTotal - Money.parse('1500.00'), Money.parse('113.60'));
    expect(result.belowMinimum, isFalse);
  });

  test('receives the boxes into stock', () async {
    await savePurchase(theMockupInvoice());

    expect((await store.itemById(1))!.stockPacks, 22);
    expect((await store.itemById(2))!.stockPacks, 40);
    expect((await store.itemById(3))!.stockPacks, 20);
    expect((await store.itemById(4))!.stockPacks, 60);
    expect(await store.stockMovementCount(), 4);
  });

  test('counts a bonus pack into stock but not into the total', () async {
    final result = await savePurchase(PurchaseRequest(
      vendor: farmakan,
      invoiceCode: '9',
      at: saleAt,
      lines: [
        PurchaseLineDraft(item: itemNamed('سيتال 500 مجم'), packs: 10, bonus: 2),
      ],
    ));

    expect(result.invoice.grandTotal, Money.parse('85.00'));
    expect(result.invoice.boxes, 10);
    expect(result.invoice.bonusBoxes, 2);
    expect((await store.itemById(4))!.stockPacks, 42);
  });

  test('updates the shelf price and expiry from the invoice', () async {
    await savePurchase(PurchaseRequest(
      vendor: farmakan,
      invoiceCode: '9',
      at: saleAt,
      lines: [
        PurchaseLineDraft(
          item: itemNamed('سيتال 500 مجم'),
          packs: 5,
          salesPrice: Money.parse('13.00'),
          costPrice: Money.parse('9.00'),
          expiryDate: '2028-05-31',
        ),
      ],
    ));

    final item = await store.itemById(4);
    expect(item!.salesPrice, Money.parse('13.00'));
    expect(item.costPrice, Money.parse('9.00'));
    expect(item.expiryDate, '2028-05-31');
  });

  test('warns when the invoice is under the supplier minimum', () async {
    final result = await savePurchase(PurchaseRequest(
      vendor: farmakan,
      invoiceCode: '9',
      at: saleAt,
      lines: [
        PurchaseLineDraft(item: itemNamed('سيتال 500 مجم'), packs: 10),
      ],
    ));
    expect(result.belowMinimum, isTrue);
    expect(result.invoice.grandTotal, Money.parse('85.00'));
  });

  test('replaying the same invoice does not receive the stock twice', () async {
    await savePurchase(theMockupInvoice(id: 'INV-1'));
    final second = await savePurchase(theMockupInvoice(id: 'INV-1'));

    expect(second.duplicate, isTrue);
    expect(await store.purchaseCount(), 1);
    expect(await store.stockMovementCount(), 4);
    expect((await store.itemById(1))!.stockPacks, 22);
  });
}
