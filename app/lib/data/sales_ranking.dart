import 'package:pharma_core/pharma_core.dart';

/// One item as the sales history actually moved it.
///
/// The count is in strips, because that is the unit every line agrees on: a
/// box of ten sold loose is ten strips, and a box sold whole is ten as well.
class SoldItem {
  const SoldItem({
    required this.itemId,
    required this.name,
    required this.itemCode,
    required this.strips,
    required this.parts,
  });

  final int itemId;
  final String name;
  final String itemCode;
  final int strips;

  /// How many strips one box of this item holds, for saying the count back in
  /// the unit he sells in.
  final int parts;

  int get boxes => parts <= 0 ? strips : strips ~/ parts;
  int get loose => parts <= 0 ? 0 : strips % parts;

  /// «12 علبة» or «12 علبة و3 شرايط», whichever is true.
  String get counted {
    if (loose == 0) return '$boxes علبة';
    return '$boxes علبة و$loose شرايط';
  }
}

/// Ranks the items his own tickets sold, most moved first.
///
/// Returns and voided tickets are not sales and are left out, so a day of
/// returns cannot push an item up the list. Ties are broken by name so the
/// list does not shuffle between two reads of the same history.
List<SoldItem> rankBySales(List<PosTicket> tickets, {int limit = 40}) {
  final strips = <int, int>{};
  final names = <int, String>{};
  final codes = <int, String>{};
  final parts = <int, int>{};
  for (final ticket in tickets) {
    if (ticket.status == 'void' || ticket.type == 'return') continue;
    for (final line in ticket.lines) {
      final box = line.parts <= 0 ? 1 : line.parts;
      strips[line.itemId] = (strips[line.itemId] ?? 0) + line.packs * box + line.units;
      names[line.itemId] = line.name;
      codes[line.itemId] = line.itemCode;
      parts[line.itemId] = box;
    }
  }
  final ranked = [
    for (final entry in strips.entries)
      SoldItem(
        itemId: entry.key,
        name: names[entry.key] ?? '',
        itemCode: codes[entry.key] ?? '',
        strips: entry.value,
        parts: parts[entry.key] ?? 1,
      ),
  ]..sort((a, b) {
      final byCount = b.strips.compareTo(a.strips);
      return byCount != 0 ? byCount : a.name.compareTo(b.name);
    });
  return ranked.take(limit).toList();
}
