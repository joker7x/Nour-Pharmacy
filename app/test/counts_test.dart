import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/arabic_counts.dart';

/// The rule, once: 1 singular, 2 dual, 3-10 plural, 11+ singular.
void main() {
  test('Arabic counts by the number', () {
    expect(kItems.of(1), '1 صنف');
    expect(kItems.of(2), '2 صنفين');
    expect(kItems.of(3), '3 أصناف');
    expect(kItems.of(10), '10 أصناف');
    expect(kItems.of(11), '11 صنف');
    expect(kItems.of(120), '120 صنف');

    expect(kBoxes.of(1), '1 علبة');
    expect(kBoxes.of(2), '2 علبتين');
    expect(kBoxes.of(5), '5 علب');
    expect(kBoxes.of(24), '24 علبة');

    expect(kInvoices.of(1), '1 فاتورة');
    expect(kInvoices.of(2), '2 فاتورتين');
    expect(kInvoices.of(7), '7 فواتير');
    expect(kInvoices.of(37), '37 فاتورة');

    expect(kStrips.of(1), '1 شريط');
    expect(kStrips.of(2), '2 شريطين');
    expect(kStrips.of(10), '10 شرائط');

    expect(kDays.of(1), '1 يوم');
    expect(kDays.of(2), '2 يومين');
    expect(kDays.of(4), '4 أيام');
    expect(kDays.of(30), '30 يوم');
  });
}
