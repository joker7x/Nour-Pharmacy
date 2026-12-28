import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

Item item({required int id, required String code, required String name, int sales = 0, int cost = 0, int parts = 1}) =>
    Item(
      id: id,
      itemCode: code,
      name: name,
      parts: parts,
      salesPrice: Money(sales),
      costPrice: Money(cost),
    );

void main() {
  test('an uncoded sale costs 80% of what it sold for', () {
    final line = SaleLine.price(id: "l", item:       item(id: 1, code: 'I1', name: 'مبيعات غير مكودة', sales: 100, cost: 6500),
      packs: 10,
      units: 0,
    );
    expect(line.lineTotal, const Money(1000)); // 10 × 1.00
    expect(line.effectiveCost, const Money(800)); // 80% of 10.00
    expect(line.margin, const Money(200)); // the shop keeps 2.00
    // What is written on the line follows the same rule, so the server reads
    // the same number the phone does.
    expect(line.costPrice, const Money(80));
  });

  test('an item with a real cost keeps it, to the piaster', () {
    final line = SaleLine.price(id: "l", item:       item(id: 2, code: '6221032220394', name: 'سيتال', sales: 3100, cost: 2250),
      packs: 1,
      units: 0,
    );
    expect(line.effectiveCost, const Money(2250));
    expect(line.margin, const Money(850));
    expect(line.isUncoded, isFalse);
  });

  test('a line sold by the strip still charges the box it came out of', () {
    final line = SaleLine.price(id: "l", item:       item(id: 3, code: '5000456010887', name: 'بلميكورت', sales: 75200, cost: 44400, parts: 20),
      packs: 0,
      units: 2,
    );
    expect(line.effectiveCost, const Money(4440)); // 444.00 / 20 × 2
    expect(line.isUncoded, isFalse);
  });

  test('an old uncoded line written with a wrong cost is read by the rule', () {
    // The ticket already on the server: 10 units at 1.00, stored cost 65.00.
    final line = SaleLine.fromJson({
      'id': 'l1',
      'itemId': 1,
      'name': 'مبيعات غير مكودة',
      'itemCode': 'I1',
      'parts': 1,
      'packs': 10,
      'units': 0,
      'salesPrice': 1.0,
      'unitPrice': 1.0,
      'subtotal': 10.0,
      'discountAmount': 0.0,
      'lineTotal': 10.0,
      'costPrice': 65.0,
    });
    expect(line.effectiveCost, const Money(800));
    expect(line.margin, const Money(200));
  });

  test('the whole invoice from 28/12 comes out right', () {
    final ticket = PosTicket(
      id: 't1',
      ticketNumber: '49266',
      date: '28/12/2026',
      time: '20:06',
      type: 'cash',
      cashierName: 'محمد',
      shiftId: 1,
      subtotal: const Money(47070),
      discount: Money.zero,
      grandTotal: const Money(47070),
      paidAmount: const Money(48000),
      changeAmount: const Money(930),
      paymentMethod: 'cash',
      status: 'completed',
      createdAt: '2026-12-28T20:06:39',
      lines: [
        SaleLine.fromJson({'id': 'a', 'itemId': 398, 'name': 'سيتال', 'itemCode': '6221032220394', 'parts': 1, 'packs': 1, 'units': 0, 'lineTotal': 31.0, 'subtotal': 31.0, 'salesPrice': 31.0, 'unitPrice': 31.0, 'costPrice': 22.5}),
        SaleLine.fromJson({'id': 'b', 'itemId': 978, 'name': 'فاركولين', 'itemCode': '6221151000891', 'parts': 1, 'packs': 1, 'units': 0, 'lineTotal': 37.0, 'subtotal': 37.0, 'salesPrice': 37.0, 'unitPrice': 37.0, 'costPrice': 18.88}),
        SaleLine.fromJson({'id': 'c', 'itemId': 6310, 'name': 'بكتي برو', 'itemCode': '6221088030336', 'parts': 1, 'packs': 1, 'units': 0, 'lineTotal': 29.5, 'subtotal': 29.5, 'salesPrice': 29.5, 'unitPrice': 29.5, 'costPrice': 21.54}),
        SaleLine.fromJson({'id': 'd', 'itemId': 13694, 'name': 'بريدسول', 'itemCode': '6223002571208', 'parts': 1, 'packs': 1, 'units': 0, 'lineTotal': 57.0, 'subtotal': 57.0, 'salesPrice': 57.0, 'unitPrice': 57.0, 'costPrice': 44.46}),
        SaleLine.fromJson({'id': 'e', 'itemId': 8427, 'name': 'بلميكورت', 'itemCode': '5000456010887', 'parts': 20, 'packs': 0, 'units': 2, 'lineTotal': 75.2, 'subtotal': 75.2, 'salesPrice': 752.0, 'unitPrice': 37.6, 'costPrice': 444.0}),
        SaleLine.fromJson({'id': 'f', 'itemId': 3918, 'name': 'سوبراكس', 'itemCode': '6251065019849', 'parts': 1, 'packs': 1, 'units': 0, 'lineTotal': 131.0, 'subtotal': 131.0, 'salesPrice': 131.0, 'unitPrice': 131.0, 'costPrice': 77.8}),
        SaleLine.fromJson({'id': 'g', 'itemId': 4057, 'name': 'توبرادكس', 'itemCode': '5413895015755', 'parts': 1, 'packs': 1, 'units': 0, 'lineTotal': 76.0, 'subtotal': 76.0, 'salesPrice': 76.0, 'unitPrice': 76.0, 'costPrice': 61.34}),
        SaleLine.fromJson({'id': 'h', 'itemId': 4150, 'name': 'فنتولين', 'itemCode': '6221045000037', 'parts': 1, 'packs': 1, 'units': 0, 'lineTotal': 24.0, 'subtotal': 24.0, 'salesPrice': 24.0, 'unitPrice': 24.0, 'costPrice': 18.35}),
        SaleLine.fromJson({'id': 'i', 'itemId': 1, 'name': 'مبيعات غير مكودة', 'itemCode': 'I1', 'parts': 1, 'packs': 10, 'units': 0, 'lineTotal': 10.0, 'subtotal': 10.0, 'salesPrice': 1.0, 'unitPrice': 1.0, 'costPrice': 65.0}),
      ],
    );
    expect(ticket.grandTotal, const Money(47070));
    expect(ticket.cost, const Money(31727)); // 309.27 + 8.00
    expect(ticket.profit, const Money(15343)); // +153.43
  });
}
