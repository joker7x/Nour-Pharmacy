import 'package:pharma_core/pharma_core.dart';

/// One box for everything he types into: a name in either script, part of a
/// name, his own code, or a barcode off the box.
///
/// The shop's names are stored the way his old program wrote them, mostly
/// capitals: searching «Adol» for «HALDOL 50MG» used to find nothing at all,
/// because the match was case sensitive. Arabic is folded the same way a
/// pharmacist expects — أ إ آ as ا, ى as ي, ة as ه, and the vowel marks
/// dropped — so «أدول» and «ادول» are the same word.
bool itemMatchesQuery(Item item, String query) {
  final needle = foldForSearch(query);
  if (needle.isEmpty) return true;
  // A scanned barcode can carry one leading zero that the item's own number
  // does not (Interleaved 2 of 5 needs an even count of digits). Typed or
  // scanned, the same box has to find the same item.
  final digits = RegExp(r'^0+').hasMatch(needle)
      ? needle.replaceFirst(RegExp(r'^0+'), '')
      : needle;
  for (final field in <String>[
    item.name,
    item.nameAr ?? '',
    item.commercialName ?? '',
    item.activeSubstance ?? '',
    item.itemCode,
    ...item.barcodes,
  ]) {
    final folded = foldForSearch(field);
    if (folded.contains(needle)) return true;
    if (digits != needle &&
        folded.replaceFirst(RegExp(r'^0+'), '').startsWith(digits)) {
      return true;
    }
  }
  return false;
}

/// What a search compares: lower case, folded Arabic letters, no vowel marks,
/// and single spaces.
String foldForSearch(String value) => value
    .toLowerCase()
    .replaceAll(RegExp('[\u0623\u0625\u0622]'), '\u0627')
    .replaceAll('\u0649', '\u064A')
    .replaceAll('\u0629', '\u0647')
    .replaceAll(RegExp('[\u064B-\u0652\u0640]'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Whether [text] matches what he typed, ignoring where the spaces fall.
///
/// He types fast and does not remember where the space goes in a supplier's
/// name: «فارماكان» has to find «فارما كان». The first pass is the ordinary
/// folded match; the second takes the spaces out of both sides.
bool matchesLoose(String text, String needle) {
  if (needle.isEmpty) return true;
  final folded = foldForSearch(text);
  if (folded.contains(needle)) return true;
  final tight = needle.replaceAll(' ', '');
  if (tight.isEmpty) return false;
  return folded.replaceAll(' ', '').contains(tight);
}
