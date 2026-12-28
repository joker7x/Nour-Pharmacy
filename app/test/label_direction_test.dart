import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/label_design_render.dart';

/// The price and the expiry are turned a quarter turn on the sticker. They
/// read bottom-to-top, which is the direction the rotation was built for:
/// giving them the script's direction printed both of them upside down -
/// 09-29 came out as 62-60 and 150.00 as 00'0S1. This fails if that returns.
void main() {
  test('a turned column always reads the way its rotation does', () {
    for (final text in const ['09-29', '150.00', 'الصلاحية', '06-28']) {
      expect(textDirectionFor(turned: true, text: text), TextDirection.rtl,
          reason: 'turned "$text"');
    }
  });

  test('the horizontal name follows its own script', () {
    expect(textDirectionFor(turned: false, text: 'ARTICU-SAFE 50MG'),
        TextDirection.ltr);
    expect(textDirectionFor(turned: false, text: 'بنادول 500'), TextDirection.rtl);
  });
}
