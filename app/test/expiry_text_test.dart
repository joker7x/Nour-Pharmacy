import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/expiry_text.dart';

void main() {
  test('reads the four-digit month and year', () {
    expect(parseExpiry('0128'), '2028-01-01');
    expect(parseExpiry('1126'), '2026-11-01');
    expect(expiryLabel(parseExpiry('0128')!), '01/2028');
  });

  test('reads the six-digit month and year', () {
    expect(parseExpiry('012028'), '2028-01-01');
    expect(parseExpiry('122027'), '2027-12-01');
  });

  test('reads a full date and keeps the month', () {
    expect(parseExpiry('15/06/2027'), '2027-06-01');
    expect(parseExpiry('15-6-2027'), '2027-06-01');
    expect(parseExpiry('15062027'), '2027-06-01');
  });

  test('reads a month and year typed with a slash', () {
    expect(parseExpiry('01/2028'), '2028-01-01');
    expect(parseExpiry('1/28'), '2028-01-01');
  });

  test('takes Arabic-Indic digits', () {
    expect(parseExpiry('٠١٢٨'), '2028-01-01');
  });

  test('refuses a month that is not a month', () {
    expect(parseExpiry('1328'), isNull);
    expect(parseExpiry('00/2028'), isNull);
    expect(parseExpiry('ابريل'), isNull);
    expect(parseExpiry(''), isNull);
  });

  test('prints an ISO date the way his invoices write it', () {
    expect(expiryLabel('2026-11-30'), '11/2026');
    expect(expiryLabel('2028-01-01'), '01/2028');
    expect(expiryLabel('11/2026'), '11/2026');
    expect(expiryLabel(''), '');
  });
}
