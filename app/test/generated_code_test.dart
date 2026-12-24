import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/generated_code.dart';

/// His rule: a code is made on his tap, one field, and checked against the
/// whole catalogue before it is written.
void main() {
  int checkDigit(String twelve) {
    var sum = 0;
    for (var i = 0; i < twelve.length; i++) {
      final d = int.parse(twelve[i]);
      sum += i.isEven ? d : d * 3;
    }
    return (10 - sum % 10) % 10;
  }

  test('a made code is thirteen digits with a real EAN-13 check digit', () {
    for (final serial in [1, 2, 42, 999999999]) {
      final code = storeCode(serial);
      expect(code.length, 13);
      expect(code.startsWith('200'), isTrue, reason: 'in-store range');
      expect(int.parse(code[12]), checkDigit(code.substring(0, 12)));
      print('CODE serial=$serial -> $code');
    }
  });

  test('it skips a code the catalogue already carries, as a code or a barcode',
      () async {
    final first = storeCode(1);
    final second = storeCode(2);
    final store = MemoryPharmacyStore(items: [
      Item(
        id: 1,
        itemCode: first,
        name: 'صنف بكود',
        parts: 1,
        salesPrice: Money.parse('10.00'),
        costPrice: Money.parse('5.00'),
        expiryDate: '2027-01-01',
      ),
      Item(
        id: 2,
        itemCode: '6224000437435',
        name: 'صنف بباركود',
        parts: 1,
        salesPrice: Money.parse('10.00'),
        costPrice: Money.parse('5.00'),
        expiryDate: '2027-01-01',
        barcodes: [second],
      ),
    ]);
    final next = await nextFreeCode(store);
    print('CODE next free=$next (taken: $first as a code, $second as a barcode)');
    expect(next, isNot(first));
    expect(next, isNot(second));
    expect(next, storeCode(3));
  });
}
