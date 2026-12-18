import 'package:pharma_core/pharma_core.dart';

/// What the shelf is worth.
///
/// سعر البيع is the price of a whole box, so a loose unit is a fraction of one:
/// an item with 9 boxes and 1 unit of a 2-per-box item counts as 9.5 boxes.
/// The fraction is carried to the end and the total is rounded once, which is
/// how the figures tie to the piaster.
Money stockValue(List<Item> items, {bool atCost = false}) {
  var total = 0.0;
  for (final item in items) {
    if (item.hidden) continue;
    final price =
        atCost ? item.costPrice.piasters : item.salesPrice.piasters;
    // A cost of 0 is unknown, not free: it adds nothing and is not counted as
    // a real price.
    if (price == 0 && atCost) continue;
    final parts = item.parts < 1 ? 1 : item.parts;
    total += price * (item.stockPacks + item.stockUnits / parts);
  }
  return Money(total.round());
}
