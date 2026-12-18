import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/pack_size.dart';

void main() {
  test('his three examples', () {
    expect(stripsFromName('أوجمنتين 1 جم 30 قرص'), 3);
    expect(stripsFromName('ادول 500مجم 24 كابلت'), 2);
    expect(stripsFromName('كونجستال 20 قرص للبرد للكبار'), 2);
  });

  test('an English name counts too', () {
    expect(stripsFromName('SPASMOPYRALGIN 30TAB'), 3);
    expect(stripsFromName('ADOL 500MG 24TAB'), 1); // 24 is not 10s
    expect(stripsFromName('BI-ALCOFAN 150 30TAB'), 3);
  });

  test('no count in the name means a whole box, never an invented one', () {
    expect(stripsFromName('فولتارين كريم'), 1);
    expect(stripsFromName('أوجمنتين 1 جم'), 1);
    expect(stripsFromName('شامبو 200 مل'), 1);
  });

  test('a count that does not divide evenly is left alone', () {
    expect(stripsFromName('شراب 100 قرص'), 10);
    expect(stripsFromName('علبة 15 قرص'), 1);
    expect(stripsFromName('علبة 30 كبسولة'), 1);
  });
}
