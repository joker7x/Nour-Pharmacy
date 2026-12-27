import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_template.dart';

void main() {
  test('a template saved by an older build still lands on the same setting', () {
    // The shape older builds wrote: the enum's identifier spelling only.
    final legacy = LabelField.fromJson({
      'kind': 'barcode',
      'align': 'start',
      'encode': 'composite',
      'symbology': 'itf',
      'fontSize': 15,
    });
    expect(legacy.kind, LabelFieldKind.barcode);
    expect(legacy.align, LabelAlign.start);
    expect(legacy.encode, BarcodeEncode.composite);
    expect(legacy.symbology, BarcodeSymbology.itf);
    expect(legacy.fontSize, 15);
  });

  test('the names it writes do not depend on the build that wrote them', () {
    const field = LabelField(
      kind: LabelFieldKind.price,
      align: LabelAlign.end,
      encode: BarcodeEncode.itemCode,
      symbology: BarcodeSymbology.ean13,
    );
    final json = field.toJson();
    // Literal strings, so a build whose identifiers are renamed - an
    // obfuscated release - still writes something every other build reads.
    expect(json['kindWire'], 'price');
    expect(json['alignWire'], 'end');
    expect(json['encodeWire'], 'itemCode');
    expect(json['symbologyWire'], 'ean13');

    final back = LabelField.fromJson(Map<String, dynamic>.from(json));
    expect(back.kind, LabelFieldKind.price);
    expect(back.align, LabelAlign.end);
    expect(back.encode, BarcodeEncode.itemCode);
    expect(back.symbology, BarcodeSymbology.ean13);
  });

  test('an unreadable name falls back instead of throwing', () {
    final field = LabelField.fromJson({
      'kindWire': 'xyz',
      'alignWire': '',
      'encodeWire': null,
    });
    expect(field.kind, LabelFieldKind.itemName);
    expect(field.align, LabelAlign.center);
    expect(field.encode, BarcodeEncode.itemBarcode);
  });
}
