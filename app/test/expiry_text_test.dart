import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/expiry_text.dart';

/// The expiry is a month and a year, nothing else: what he types becomes
/// MM/YYYY while the digits are going in, and the store keeps YYYY-MM.
String type(String digits) {
  final formatter = ExpiryInputFormatter();
  var value = TextEditingValue.empty;
  for (final digit in digits.split('')) {
    value = formatter.formatEditUpdate(
      value,
      TextEditingValue(
          text: value.text + digit,
          selection: TextSelection.collapsed(offset: value.text.length + 1)),
    );
  }
  return value.text;
}

void main() {
  test('his own string, one character at a time: 1/2029', () {
    expect(type('1'), '1');
    expect(type('1/'), '1/');
    expect(type('1/2'), '1/2');
    expect(type('1/20'), '01/20');
    expect(type('1/202'), '01/202');
    expect(type('1/2029'), '01/2029');
  });

  test('a two-digit year becomes 20YY when he leaves the field', () {
    final formatter = ExpiryInputFormatter();
    var value = TextEditingValue.empty;
    for (final char in '9/27'.split('')) {
      value = formatter.formatEditUpdate(
          value,
          TextEditingValue(
              text: value.text + char,
              selection:
                  TextSelection.collapsed(offset: value.text.length + 1)));
    }
    expect(value.text, '09/27');
    expect(formatter.complete(), '09/2027');
  });

  test('the field shows MM/YYYY as the digits go in', () {
    expect(type('0'), '0');
    expect(type('01'), '01');
    expect(type('012'), '01/2');
    expect(type('0128'), '01/2028');
    expect(type('01202'), '01/202');
    expect(type('012028'), '01/2028');
  });

  test('an eighth digit cannot be typed', () {
    expect(type('01062029'), '01/0620');
    expect(type('01202899'), '01/2028');
  });

  test('what the field shows reads back as a month', () {
    expect(parseExpiry('01/2028'), '2028-01');
    expect(parseExpiry('01/28'), '2028-01');
    expect(parseExpiry('012028'), '2028-01');
    expect(parseExpiry('0128'), '2028-01');
    expect(parseExpiry('15/06/2027'), '2027-06');
    expect(parseExpiry('٠١٢٨'), '2028-01');
  });

  test('a month that is not a month is refused', () {
    expect(parseExpiry('1328'), isNull);
    expect(parseExpiry('00/2028'), isNull);
    expect(parseExpiry('ابريل'), isNull);
    expect(parseExpiry(''), isNull);
  });

  test('the catalog date drops its day on the way to a line', () {
    expect(expiryLabel('2026-11-30'), '11/2026');
    expect(expiryLabel('2027-06'), '06/2027');
    expect(expiryLabel(''), '');
    expect(expiryToDate('2028-01'), '2028-01-01');
    expect(expiryToDate('2026-11-30'), '2026-11-01');
  });
}
