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

/// The price of [units] strips, charged the only way the data allows.
///
/// A whole box's worth of strips is charged at the box price, so a box always
/// costs exactly what the shelf says however the division falls: 3 strips of a
/// 25.00 box that holds 3 is 25.00, never 3 × 8.33 = 24.99. Only the strips
/// left over inside a box go at the rounded strip price.
Money stripsTotal(Money packPrice, int parts, int units) {
  if (units <= 0) return Money.zero;
  final per = parts < 1 ? 1 : parts;
  final boxes = units ~/ per;
  final loose = units % per;
  return packPrice.times(boxes) +
      (loose == 0 ? Money.zero : stripPriceOf(packPrice, per).times(loose));
}
