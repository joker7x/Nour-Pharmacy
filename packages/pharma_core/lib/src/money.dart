/// Money is an integer number of piasters everywhere (1 EGP = 100 piasters).
///
/// The desktop app stores money as floating point. That is where its rounding
/// errors come from, so this app never does: every amount is an [int] of
/// piasters, and [toPostgres] renders it as `NUMERIC(12,2)` on the way out.
class Money implements Comparable<Money> {
  const Money(this.piasters);

  /// The amount in piasters, the only representation that is ever stored.
  final int piasters;

  static const Money zero = Money(0);

  factory Money.egp(int pounds) => Money(pounds * 100);

  /// Parses `87.50`, `1,613.60`, `-2.40`, `242.6`. Never rounds silently:
  /// more than two decimals is a [FormatException].
  factory Money.parse(String input) {
    var text = input.trim().replaceAll(',', '').replaceAll(' ', '');
    if (text.isEmpty) throw FormatException('empty amount', input);
    var negative = false;
    if (text.startsWith('-')) {
      negative = true;
      text = text.substring(1);
    }
    final pieces = text.split('.');
    if (pieces.length > 2) throw FormatException('bad amount', input);
    final whole = pieces.first.isEmpty ? '0' : pieces.first;
    if (!RegExp(r'^\d+$').hasMatch(whole)) {
      throw FormatException('bad amount', input);
    }
    var fraction = pieces.length == 2 ? pieces[1] : '';
    if (fraction.length > 2) throw FormatException('too many decimals', input);
    fraction = fraction.padRight(2, '0');
    final value = int.parse(whole) * 100 + int.parse(fraction);
    return Money(negative ? -value : value);
  }

  static Money? tryParse(String input) {
    try {
      return Money.parse(input);
    } on FormatException {
      return null;
    }
  }

  bool get isNegative => piasters < 0;
  bool get isZero => piasters == 0;

  Money operator +(Money other) => Money(piasters + other.piasters);
  Money operator -(Money other) => Money(piasters - other.piasters);
  Money operator -() => Money(-piasters);
  Money times(int count) => Money(piasters * count);

  /// [basisPoints] is a percentage in hundredths: 1000 is 10.00%.
  /// Rounds half away from zero, so 2.25% of 1.00 is 0.02, not 0.02/0.01
  /// depending on the platform.
  Money percent(int basisPoints) =>
      Money(roundHalfAwayFromZero(piasters * basisPoints, 10000));

  Money clampZero() => piasters < 0 ? zero : this;

  Money abs() => piasters < 0 ? Money(-piasters) : this;

  double get asDouble => piasters / 100;

  /// `87.50` — the form Postgres `NUMERIC(12,2)` takes.
  String get plain {
    final sign = piasters < 0 ? '-' : '';
    final absolute = piasters.abs();
    final fraction = (absolute % 100).toString().padLeft(2, '0');
    return '$sign${absolute ~/ 100}.$fraction';
  }

  /// `1,613.60` — what the UI prints.
  String get grouped {
    final negative = piasters < 0;
    final body = plain.replaceFirst('-', '');
    final dot = body.indexOf('.');
    final whole = body.substring(0, dot);
    final fraction = body.substring(dot);
    final buffer = StringBuffer();
    for (var i = 0; i < whole.length; i++) {
      if (i > 0 && (whole.length - i) % 3 == 0) buffer.write(',');
      buffer.write(whole[i]);
    }
    return '${negative ? '-' : ''}$buffer$fraction';
  }

  /// JSON number for the `lines` JSONB, matching the desktop shape.
  num get asJson => asDouble;

  String toPostgres() => plain;

  @override
  int compareTo(Money other) => piasters.compareTo(other.piasters);

  bool operator <(Money other) => piasters < other.piasters;
  bool operator <=(Money other) => piasters <= other.piasters;
  bool operator >(Money other) => piasters > other.piasters;
  bool operator >=(Money other) => piasters >= other.piasters;

  @override
  bool operator ==(Object other) => other is Money && other.piasters == piasters;

  @override
  int get hashCode => piasters.hashCode;

  @override
  String toString() => plain;
}

/// Integer division rounded half away from zero.
int roundHalfAwayFromZero(int numerator, int denominator) {
  if (denominator <= 0) throw ArgumentError.value(denominator, 'denominator');
  final negative = numerator < 0;
  final absolute = numerator.abs();
  final quotient = (absolute + denominator ~/ 2) ~/ denominator;
  return negative ? -quotient : quotient;
}
