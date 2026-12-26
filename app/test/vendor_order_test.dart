import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/vendor_order.dart';

/// The order the supplier list and the picker both open on.
void main() {
  final vendors = [
    for (var i = 1; i <= 6; i++) Vendor(id: i, name: 'مورد $i'),
  ];

  test('this month first by amount, then everyone else by name', () {
    final ordered = orderVendorsByActivity(vendors, {3: 50000, 5: 900000});
    expect(ordered.take(2).map((v) => v.id), [5, 3]);
    expect(ordered.skip(2).map((v) => v.name), [
      'مورد 1',
      'مورد 2',
      'مورد 4',
      'مورد 6',
    ]);
  });

  test('a supplier with no invoices is never ahead of one with invoices', () {
    final ordered = orderVendorsByActivity(vendors, {6: 1});
    expect(ordered.first.id, 6);
  });

  test('nobody bought anything: the list is by name, not by table order', () {
    final ordered = orderVendorsByActivity(vendors.reversed.toList(), {});
    expect(ordered.map((v) => v.id), [1, 2, 3, 4, 5, 6]);
  });

  test('the count is the suppliers who bought something', () {
    expect(activeVendorCount({1: 0, 2: 500, 3: 0}), 1);
  });
}
