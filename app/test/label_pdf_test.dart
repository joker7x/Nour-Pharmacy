import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/features/more/label_print.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('writes the label pdf for inspection', () async {
    const item = Item(
      id: 1,
      itemCode: '6221046100123',
      name: 'أوجمنتين 1 جم',
      parts: 10,
      salesPrice: Money(8750),
      costPrice: Money(6200),
      stockPacks: 24,
      minStockAlert: 10,
      expiryDate: '2027-09-30',
    );
    final bytes = await labelPdf(item: item, copies: 2);
    final file = File('/tmp/label.pdf');
    await file.writeAsBytes(bytes);
    expect(bytes.length, greaterThan(1000));
  });
}
