import 'package:pharma_core/pharma_core.dart';

/// The item behind a scanned code, matched on exactly the number the label
/// carried.
///
/// A sticker printed here can carry the box's barcode, his own numeric code,
/// or — when the count of digits is odd — that same code with one leading
/// zero, which is what Interleaved 2 of 5 needs. The scanner hands back the
/// zero too, so it is dropped here before giving up.
Future<Item?> itemForScan(PharmacyStore store, String scanned) async {
  final code = scanned.trim();
  if (code.isEmpty) return null;
  final tries = <String>{code};
  final stripped = code.replaceFirst(RegExp(r'^0+'), '');
  if (stripped.isNotEmpty && stripped != code) tries.add(stripped);
  for (final candidate in tries) {
    final item = await store.itemByCode(candidate);
    if (item != null) return item;
  }
  return null;
}
