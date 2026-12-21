import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_template.dart';

/// The bar carries what he told it to carry: the box's own barcode when the
/// item has one, and never the app's internal code unless he asked for it.
void main() {
  test('the barcode field prefers the box barcode over the item code', () {
    const values = LabelValues(
      pharmacy: 'صيدلية النور',
      itemName: 'أوجمنتين 1 جم',
      price: '87.50 جم',
      code: '100001',
      barcode: '6224008407430',
      expiry: '06/2028',
    );
    const field = LabelField(kind: LabelFieldKind.barcode);

    expect(values.forField(field), '6224008407430');
    expect(values.forField(field.copyWith(encode: BarcodeEncode.itemCode)),
        '100001');

    // An item with no barcode on its box falls back to the code rather than
    // printing an empty bar.
    const bare = LabelValues(
      pharmacy: 'صيدلية النور',
      itemName: 'أوجمنتين 1 جم',
      price: '87.50 جم',
      code: '100001',
      barcode: '',
      expiry: '06/2028',
    );
    expect(bare.forField(field), '100001');
  });
}
