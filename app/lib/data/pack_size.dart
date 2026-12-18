/// How many strips are inside one box, read off the item's own name.
///
/// His rule: "30 قرص" is 3 strips of 10, "24 كابلت" is 2 of 12, "20 قرص" is 2
/// of 10. A name with no count in it stays a whole box: no strip count is ever
/// invented, and a count that does not divide evenly is not forced.
library;

const _tabletWords = ['قرص', 'اقراص', 'أقراص', 'تابلت', 'tab', 'tabs', 'tablet', 'tablets'];
const _capsuleWords = ['كبسولة', 'كبسولات', 'كابلت', 'cap', 'caps', 'capsule', 'capsules'];

/// The number in the name followed by what it counts.
final _countInName = RegExp(
  r'(\d+)\s*(' +
      [..._tabletWords, ..._capsuleWords].join('|') +
      r')(?![a-z])',
  caseSensitive: false,
);

/// Strips per box for [name], or 1 when the name carries no count.
int stripsFromName(String name) {
  final match = _countInName.firstMatch(name);
  if (match == null) return 1;
  final count = int.tryParse(match.group(1) ?? '');
  final word = (match.group(2) ?? '').toLowerCase();
  if (count == null || count <= 0) return 1;
  final stripSize = _capsuleWords.contains(word) ? 12 : 10;
  if (count < stripSize || count % stripSize != 0) return 1;
  return count ~/ stripSize;
}
