import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

void main() {
  group('Money', () {
    test('parses what the pharmacist types', () {
      expect(Money.parse('87.50').piasters, 8750);
      expect(Money.parse('1,613.60').piasters, 161360);
      expect(Money.parse('242.6').piasters, 24260);
      expect(Money.parse('-2.40').piasters, -240);
      expect(Money.parse('0').piasters, 0);
    });

    test('refuses to round silently', () {
      expect(() => Money.parse('2.405'), throwsFormatException);
      expect(() => Money.parse('abc'), throwsFormatException);
      expect(Money.tryParse(''), isNull);
    });

    test('formats for the screen and for Postgres', () {
      expect(Money.parse('4820.50').grouped, '4,820.50');
      expect(Money.parse('1613.6').grouped, '1,613.60');
      expect(Money.parse('242.6').plain, '242.60');
      expect(Money.parse('-2.4').plain, '-2.40');
      expect(Money.parse('242.6').toPostgres(), '242.60');
    });

    test('percent rounds half away from zero, never to the float', () {
      expect(Money.parse('24.00').percent(1000), Money.parse('2.40'));
      expect(Money.parse('0.01').percent(5000), Money.parse('0.01'));
      expect(Money.parse('0.01').percent(4900), Money.zero);
      expect(Money.parse('100.00').percent(1500), Money.parse('15.00'));
    });

    test('adds without drift over a thousand lines', () {
      var total = Money.zero;
      for (var i = 0; i < 1000; i++) {
        total = total + Money.parse('0.10');
      }
      expect(total, Money.parse('100.00'));
      expect(total.plain, '100.00');
    });
  });

  group('strip price', () {
    test('divides an even pack exactly', () {
      expect(stripPriceOf(Money.parse('87.50'), 10), Money.parse('8.75'));
      expect(stripPriceOf(Money.parse('24.00'), 10), Money.parse('2.40'));
      expect(stripPriceOf(Money.parse('46.00'), 10), Money.parse('4.60'));
    });

    test('rounds an uneven pack to the piaster', () {
      expect(stripPriceOf(Money.parse('10.00'), 3), Money.parse('3.33'));
    });

    test('a pack sold whole never drifts', () {
      final line = SaleLine.price(
        id: 'L1',
        item: Item(
          id: 9,
          itemCode: '9',
          name: 'x',
          parts: 3,
          salesPrice: Money.parse('10.00'),
          costPrice: Money.parse('7.00'),
        ),
        packs: 1,
      );
      expect(line.subtotal, Money.parse('10.00'));
    });
  });
}
