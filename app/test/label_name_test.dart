import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/label_printer.dart';
import 'package:pharmacy_app/data/label_template.dart';

/// The sticker printed another pharmacy's name. This pins where the name comes
/// from: his label setting, then his shop name, then nothing.
void main() {
  final item = Item(
    id: 1,
    itemCode: '7000000000011',
    name: 'لومبين لوبس',
    parts: 7,
    salesPrice: Money.parse('19.80'),
    costPrice: Money.parse('12.00'),
    stockPacks: 38,
    minStockAlert: 13,
    expiryDate: '2027-09-30',
    barcodes: const ['7000000000011'],
  );

  test('the sticker takes the shop name from settings', () {
    final values = labelValuesFor(item, {'shop_name': 'صيدلية تجريبية'});
    print('LABEL pharmacy="${values.pharmacy}"');
    expect(values.pharmacy, 'صيدلية تجريبية');
  });

  test('the label setting wins when he set one', () {
    final values = labelValuesFor(
        item, {'shop_name': 'صيدلية النور', 'label.pharmacy': 'نور فارما'});
    print('LABEL own setting="${values.pharmacy}"');
    expect(values.pharmacy, 'نور فارما');
  });

  test('with nothing set the sticker carries no name, never a sample', () {
    final values = labelValuesFor(item, const {});
    print('LABEL empty="${values.pharmacy}"');
    expect(values.pharmacy, isEmpty);
  });

  test('a stored sample name reads as no name, so it stops printing', () {
    final values = labelValuesFor(item,
        {'shop_name': 'صيدلية النور', 'label.pharmacy': 'صيدلية الزين الحديثة'});
    print('LABEL stored sample -> "${values.pharmacy}"');
    expect(values.pharmacy, 'صيدلية النور');
  });

  test('no sample pharmacy name is left in the template', () {
    final template = LabelTemplate.shipped;
    final values = labelValuesFor(item, const {});
    final field = template.fields
        .firstWhere((f) => f.kind == LabelFieldKind.pharmacy);
    print('LABEL printed="${values.forField(field)}"');
    expect(values.forField(field), isEmpty);
    expect(values.forField(field).contains('الزين'), isFalse);
  });
}
