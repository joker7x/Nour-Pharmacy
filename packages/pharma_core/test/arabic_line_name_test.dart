import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

Item _item({String? nameAr}) => Item(
      id: 1,
      itemCode: '6224000437435',
      name: 'OPLEX 125ML SYP',
      nameAr: nameAr,
      parts: 1,
      salesPrice: Money.parse('46.00'),
      costPrice: Money.parse('34.00'),
      stockPacks: 5,
    );

void main() {
  test('the line carries the Arabic name when the catalogue has one', () {
    final line = SaleLine.price(
        id: 'l1', item: _item(nameAr: 'أوبلكس شراب 125 مل'), packs: 1);
    print('LINE name=${line.name}');
    expect(line.name, 'أوبلكس شراب 125 مل');
  });

  test('an item with no Arabic name keeps the one it has', () {
    final line = SaleLine.price(id: 'l2', item: _item(), packs: 1);
    print('LINE fallback=${line.name}');
    expect(line.name, 'OPLEX 125ML SYP');
  });
}
