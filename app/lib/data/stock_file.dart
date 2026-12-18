import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pharma_core/pharma_core.dart';

/// The shop's own stock list, bundled with the app: 2,243 rows of
/// pharmafly-clean-v4, loaded once into the store.
///
/// Nothing here is invented. An empty cell in the file stays empty: a row with
/// no barcode has no barcode (it is not filled with the item code), a row with
/// no expiry has no expiry (no sentinel date), and the price and cost are the
/// two columns of the file as they stand.
Future<List<Item>> loadStockFile() async {
  final raw = await rootBundle.loadString('assets/stock_v4.json');
  final rows = jsonDecode(raw) as List<dynamic>;
  final items = <Item>[];
  for (final row in rows) {
    final map = row as Map<String, dynamic>;
    items.add(Item(
      id: 0, // the store hands out the id when it saves the row
      itemCode: map['code'] as String,
      name: map['name'] as String,
      barcode: map['barcode'] as String?,
      englishName: map['en'] as String?,
      company: map['company'] as String?,
      category: map['section'] as String,
      matchState: map['state'] as String,
      // The list counts whole boxes and says nothing about strips inside
      // them, so nothing is assumed: one part means the box is not divided.
      parts: 1,
      salesPrice: Money.parse(map['price'] as String),
      costPrice: Money.parse(map['cost'] as String),
      stockPacks: map['qty'] as int,
      // The list has no reorder point, so none is invented: nothing is
      // flagged as short until he sets a limit on the item himself.
      minStockAlert: 0,
      expiryDate: (map['expiry'] as String?) ?? '',
    ));
  }
  return items;
}
