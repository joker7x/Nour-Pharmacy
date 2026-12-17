import 'money.dart';

/// Price of one strip inside a pack.
///
/// A pack that does not divide evenly (10.00 over 3 strips) rounds to the
/// nearest piaster; a whole pack always sells at its own price, so a full
/// pack never drifts from the shelf price because of this.
Money stripPriceOf(Money packPrice, int parts) {
  if (parts <= 1) return packPrice;
  return Money(roundHalfAwayFromZero(packPrice.piasters, parts));
}
