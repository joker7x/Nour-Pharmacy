import 'package:pharma_core/pharma_core.dart';

/// The code the app makes when he taps «اعمل كود»: thirteen digits, in the
/// 200–299 range, which GS1 reserves for a shop's own in-store codes.
///
/// It is not invented at save any more. A new item starts with no code, and a
/// code exists only because he asked for one — his rule. And it is checked
/// against the whole catalogue, codes and barcodes both, so a sticker cannot
/// scan to a different product.
String storeCode(int serial) {
  final body = '200${serial.toString().padLeft(9, '0')}';
  return '$body${_checkDigit(body)}';
}

/// The EAN-13 check digit: digits alternate weight 1 and 3 from the left.
int _checkDigit(String twelve) {
  var sum = 0;
  for (var i = 0; i < twelve.length; i++) {
    final digit = int.parse(twelve[i]);
    sum += i.isEven ? digit : digit * 3;
  }
  return (10 - sum % 10) % 10;
}

/// The first store code no item carries, as its own code or as a barcode.
Future<String> nextFreeCode(PharmacyStore store) async {
  final taken = <String>{};
  for (final item in await store.allItems()) {
    final code = item.itemCode.trim();
    if (code.isNotEmpty) taken.add(code);
    for (final barcode in item.barcodes) {
      final value = barcode.trim();
      if (value.isNotEmpty) taken.add(value);
    }
  }
  for (var serial = 1; serial <= 999999999; serial++) {
    final candidate = storeCode(serial);
    if (!taken.contains(candidate)) return candidate;
  }
  throw StateError('مفيش كود فاضي');
}
