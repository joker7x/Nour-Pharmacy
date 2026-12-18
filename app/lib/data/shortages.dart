import 'package:pharma_core/pharma_core.dart';

/// Whether an item is a shortage: an operation has touched it — a sale, a
/// purchase invoice, an order to a supplier, a return — and its stock is under
/// its own حد النواقص.
///
/// An item he has never touched is never a shortage, even at zero: the catalog
/// is what he could buy, and نواقص is what he actually worked through. That is
/// why the screen starts empty and fills as he works.
bool isShortage(Item item, Set<int> moved) =>
    !item.hidden && moved.contains(item.id) && item.isBelowMin;
