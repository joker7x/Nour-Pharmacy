import 'dart:math';

/// Generates the client-side ids the app writes to Postgres.
abstract class IdGenerator {
  String next();
}

/// ULID: 48-bit millisecond timestamp + 80 random bits, Crockford base32.
/// Lexicographic order matches creation order, which keeps the sync outbox
/// and the invoice list in the right order without a server round trip.
class UlidGenerator implements IdGenerator {
  UlidGenerator({DateTime Function()? clock, Random? random})
      : _clock = clock ?? DateTime.now,
        _random = random ?? Random.secure();

  static const String _alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

  final DateTime Function() _clock;
  final Random _random;
  int _lastMillis = 0;
  final List<int> _lastRandom = List<int>.filled(10, 0);

  @override
  String next() {
    final millis = _clock().millisecondsSinceEpoch;
    if (millis <= _lastMillis) {
      // Same millisecond (or a clock that stepped back): keep the id unique
      // and ordered by incrementing the random tail.
      for (var i = 9; i >= 0; i--) {
        if (_lastRandom[i] < 255) {
          _lastRandom[i]++;
          break;
        }
        _lastRandom[i] = 0;
      }
    } else {
      _lastMillis = millis;
      for (var i = 0; i < 10; i++) {
        _lastRandom[i] = _random.nextInt(256);
      }
    }
    return _encodeTime(_lastMillis) + _encodeRandom(_lastRandom);
  }

  String _encodeTime(int millis) {
    final buffer = StringBuffer();
    for (var i = 9; i >= 0; i--) {
      buffer.write(_alphabet[(millis >> (i * 5)) & 0x1F]);
    }
    return buffer.toString();
  }

  String _encodeRandom(List<int> bytes) {
    final buffer = StringBuffer();
    var bits = 0;
    var value = 0;
    for (final byte in bytes) {
      value = (value << 8) | byte;
      bits += 8;
      while (bits >= 5) {
        buffer.write(_alphabet[(value >> (bits - 5)) & 0x1F]);
        bits -= 5;
      }
    }
    if (bits > 0) buffer.write(_alphabet[(value << (5 - bits)) & 0x1F]);
    return buffer.toString();
  }
}

/// Deterministic ids for tests: `T1`, `T2`, ... with a fixed prefix.
class SequentialIdGenerator implements IdGenerator {
  SequentialIdGenerator({this.prefix = 'ID'});
  final String prefix;
  int _counter = 0;

  @override
  String next() => '$prefix-${++_counter}';
}
