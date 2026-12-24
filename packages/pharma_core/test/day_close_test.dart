import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  late MemoryPharmacyStore store;
  late SaveSale saveSale;

  setUp(() {
    store = MemoryPharmacyStore(items: shelf, vendors: [farmakan]);
    saveSale = SaveSale(store: store, clock: () => saleAt);
  });

  SaleRequest sale(String id, String payment) => SaleRequest(
        ticketId: id,
        shiftId: saleShiftId,
        cashierName: cashier,
        at: saleAt,
        paymentMethod: payment,
        lines: [
          SaleLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 2),
          SaleLineDraft(
              item: itemNamed('كتافلام 50 مجم'), packs: 1, discountBasisPoints: 1000),
          SaleLineDraft(item: itemNamed('فولتارين إيمولجيل'), packs: 1),
        ],
      );

  test('totals the day from the tickets alone', () async {
    await saveSale(sale('T1', 'cash'));
    final totals = await DayClose(store)('2026-12-17');

    expect(totals.ticketCount, 1);
    expect(totals.gross, Money.parse('242.60'));
    expect(totals.returns, Money.zero);
    expect(totals.net, Money.parse('242.60'));
    expect(totals.discount, Money.parse('2.40'));
    expect(totals.cash, Money.parse('242.60'));
    expect(totals.card, Money.zero);
    expect(totals.packsSold, 4);
    expect(totals.stripsSold, 0);
    expect(totals.cost, Money.parse('175.40'));
    expect(totals.profit, Money.parse('67.20'));
    expect(totals.average, Money.parse('242.60'));
  });

  test('splits cash, card and credit', () async {
    await saveSale(sale('T1', 'cash'));
    await saveSale(sale('T2', 'card'));
    await saveSale(sale('T3', 'credit'));
    final totals = await DayClose(store)('2026-12-17');

    expect(totals.ticketCount, 3);
    expect(totals.net, Money.parse('727.80'));
    expect(totals.cash, Money.parse('242.60'));
    expect(totals.card, Money.parse('242.60'));
    expect(totals.credit, Money.parse('242.60'));
    expect(totals.average, Money.parse('242.60'));
    expect(totals.drawerCash, Money.parse('242.60'));
  });

  test('an empty day totals to zero, not to an error', () async {
    final totals = await DayClose(store)('2026-12-18');
    expect(totals.ticketCount, 0);
    expect(totals.net, Money.zero);
    expect(totals.average, Money.zero);
  });

  test('the report carries the numbers as Postgres decimals', () async {
    await saveSale(sale('T1', 'cash'));
    final json = (await DayClose(store)('2026-12-17')).toJson();
    expect(json['net'], '242.60');
    expect(json['profit'], '67.20');
    expect(json['tickets'], 1);
  });
}
