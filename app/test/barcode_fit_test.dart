import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/barcode_fit.dart';
import 'package:pharmacy_app/data/label_template.dart';

void main() {
  const room = 280; // the 38 mm label's bar band, 12 dots in from each edge

  test('a real box code is an EAN-13 and prints as one', () {
    expect(isEan13('6224000437435'), isTrue);
    expect(isEan13('6224008407430'), isTrue);
    expect(isEan13('6224000437436'), isFalse, reason: 'wrong check digit');
    expect(isEan13('622400043743'), isFalse, reason: 'twelve digits');

    final fit = fitBarcode('6224000437435', room: room)!;
    expect(fit.symbology, BarcodeSymbology.ean13);
    expect(fit.modules, 95);
    expect(fit.module, 2);
    expect(fit.dots, 190);
    expect(fit.dots + 20, lessThanOrEqualTo(room), reason: 'quiet zone fits');
  });

  test('the module width is what the paper leaves, never the paper itself', () {
    // A short internal code gets a wider module, because it can.
    final short = fitBarcode('I69881', room: room)!;
    expect(short.modules, 101);
    expect(short.module, 2);
    expect(short.dots, 202);

    // Sixteen digits are 134 modules: they still fit at two dots a module,
    // 268 dots of bars, once the white is down to the least a scanner takes.
    expect(fitBarcode('0100707387769383', room: room)!.dots, 268);
    // Twelve digits do fit, and so does the thirteen-digit EAN.
    expect(fitBarcode('622400840743', room: room)!.dots, 224);
  });

  test('the composite bar carries the code and the price', () {
    expect(compositePayload(code: '69881', price: '87.50 جم'),
        '26988108750');
    expect(compositePayload(code: '69881', price: '87.50 جم', expiry: '06/2028'),
        '169881087500628');
    expect(compositePayload(code: 'I1', price: '87.50'), isNull,
        reason: 'a code that is not digits has no place in a digit payload');

    // Sixteen digits do not fit the 38 mm band at a readable module width.
    expect(fitBarcode('169881087500628', room: room, allowEan: false), isNull);
    final short = fitBarcode('26988108750', room: room, allowEan: false)!;
    expect(short.symbology, BarcodeSymbology.code128);
    expect(short.modules, 123);
    expect(short.dots, 246);
  });

  test('the label drops the expiry, then the box barcode, before the bar', () {
    const field = LabelField(kind: LabelFieldKind.barcode);
    const values = LabelValues(
      pharmacy: 'صيدلية النور',
      itemName: 'أوجمنتين 1 جم',
      price: '87.50 جم',
      code: '69881',
      expiry: '06/2028',
    );
    final composite = field.copyWith(encode: BarcodeEncode.composite);
    expect(values.forField(composite), '169881087500628');
    expect(values.barPayload(composite, room: room), '26988108750');

    // On a label wide enough for it, the expiry rides along and there is
    // nothing to say.
    expect(values.barPayload(composite, room: 400), '169881087500628');
    expect(values.barChoice(composite, room: 400).note, isNull);

    // A thirteen-digit box barcode does not fit with a price on 38 mm, so the
    // bar quietly uses his own short code instead of asking him to choose.
    const both = LabelValues(
      pharmacy: 'صيدلية النور',
      itemName: 'أوجمنتين 1 جم',
      price: '87.50 جم',
      code: '69881',
      barcode: '6224000437435',
      expiry: '06/2028',
    );
    final choice = both.barChoice(composite, room: room);
    expect(choice.value, '26988108750');
    expect(choice.note, contains('استخدمت كود الصنف'));

    // When the code itself is thirteen digits, the bar still goes out with the
    // code on it: a label that scans beats a label with no bar.
    const long = LabelValues(
      pharmacy: 'صيدلية النور',
      itemName: 'أوجمنتين 1 جم',
      price: '87.50 جم',
      code: '6224000437435',
    );
    final plain = long.barChoice(composite, room: room);
    expect(plain.value, '6224000437435');
    expect(plain.allowEan, isTrue);
    expect(plain.note, contains('السعر مش داخل في البار'));
  });
}
