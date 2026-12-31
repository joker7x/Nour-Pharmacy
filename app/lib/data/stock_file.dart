import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pharma_core/pharma_core.dart';

/// His whole catalog, bundled with the app: 14,183 rows of pharmafly-catalog-v5.
///
/// Nothing here is invented. A blank stays blank: no barcode becomes an empty
/// list (never the item code), no expiry stays empty (never a sentinel date),
/// and a cost of 0 is loaded as 0 — unknown, not free.
Future<List<Item>> loadStockFile() async {
  // The catalog is 3.8 MB of JSON and 350 KB gzipped, and it is the single
  // biggest thing in the APK. It is read once, on the first launch, so the
  // unzip costs nothing he can feel and the download he installs is smaller.
  final packed = await rootBundle.load('assets/catalog_v5.json.gz');
  final raw = utf8.decode(gzip.decode(
      packed.buffer.asUint8List(packed.offsetInBytes, packed.lengthInBytes)));
  final rows = jsonDecode(raw) as List<dynamic>;
  final items = <Item>[];
  for (final row in rows) {
    final map = row as Map<String, dynamic>;
    final parts = (map['parts'] as int?) ?? 1;
    final cost = map['cost'] as String;
    final note = map['note'] as String?;
    items.add(Item(
      id: 0, // the store hands out the id when it saves the row
      itemCode: map['code'] as String,
      name: map['name'] as String,
      nameAr: map['nameAr'] as String?,
      barcodes: (map['barcodes'] as List<dynamic>).cast<String>(),
      category: map['section'] as String,
      form: map['form'] as String?,
      // The catalog's own unit count; a 0 would be a broken row, so it is
      // normalised to a whole box and the note on the row is what tells him.
      parts: parts < 1 ? 1 : parts,
      salesPrice: Money.parse(map['price'] as String),
      costPrice: Money.parse(cost),
      stockPacks: map['packs'] as int,
      stockUnits: map['units'] as int,
      minStockAlert: map['minAlert'] as int,
      expiryDate: (map['expiry'] as String?) ?? '',
      matchState: note ?? (parts < 1 ? 'راجع عدد العلبة' : null),
    ));
  }
  return items;
}
