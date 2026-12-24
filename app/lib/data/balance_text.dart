import 'package:pharma_core/pharma_core.dart';

/// A balance split for the screens that print one: the whole boxes, and the
/// loose strips beside them.
class BalanceText {
  const BalanceText({
    required this.main,
    required this.unit,
    this.tail,
    this.negative = false,
  });

  /// The big figure.
  final String main;

  /// The word after it: علبة, or شريط for a deficit.
  final String unit;

  /// The loose strips, when there are some.
  final String? tail;

  /// True when the shelf went below zero, which prints in red.
  final bool negative;
}

/// The balance as the screens print it. Stock can go below zero — he sells
/// what is not on the shelf — and a deficit prints as one minus figure in
/// strips, never as a box count that hides it.
BalanceText balanceText(Item item) {
  final strips = item.stripsOnHand;
  if (strips < 0) {
    return BalanceText(
      main: '$strips',
      unit: item.parts > 1 ? 'شريط' : 'علبة',
      negative: true,
    );
  }
  return BalanceText(
    main: '${item.stockPacks}',
    unit: 'علبة',
    tail: item.stockUnits > 0 ? '+ ${item.stockUnits} شريط' : null,
  );
}
