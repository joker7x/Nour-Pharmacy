/// A counted noun in Arabic: the number decides the word.
///
/// 1 takes the singular (علبة), 2 takes the dual (علبتين), 3 to 10 take the
/// plural (علب), and 11 and up go back to the singular (11 علبة). Writing that
/// rule once here is the only way the same mistake does not come back in every
/// string that counts something.
/// 2243 → 2,243. Every number on the screens carries its groups, the way he
/// reads a figure off a paper invoice.
String groupDigits(int value) {
  final digits = value.abs().toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return value < 0 ? '-$out' : out.toString();
}

class Counted {
  const Counted({required this.one, required this.two, required this.many});

  /// 1, 11, 12, 100 …
  final String one;

  /// 2, the dual form: صنفين، علبتين.
  final String two;

  /// 3 to 10: أصناف، علب.
  final String many;

  /// `1 صنف`, `2 صنفين`, `5 أصناف`, `12 صنف`.
  String of(int count) {
    final value = count.abs();
    if (value == 2) return '2 $two';
    if (value >= 3 && value <= 10) return '$value $many';
    return '${groupDigits(value)} $one';
  }

  /// The bare noun, for a label with no number in front of it.
  String get noun => one;
}

const Counted kItems = Counted(one: 'صنف', two: 'صنفين', many: 'أصناف');
const Counted kBoxes = Counted(one: 'علبة', two: 'علبتين', many: 'علب');
const Counted kInvoices = Counted(one: 'فاتورة', two: 'فاتورتين', many: 'فواتير');
const Counted kSeconds = Counted(one: 'ثانية', two: 'ثانيتين', many: 'ثواني');
const Counted kSuppliers = Counted(one: 'مورد', two: 'موردين', many: 'موردين');
const Counted kCustomers = Counted(one: 'عميل', two: 'عميلين', many: 'عملاء');
const Counted kDays = Counted(one: 'يوم', two: 'يومين', many: 'أيام');
const Counted kStrips = Counted(one: 'شريط', two: 'شريطين', many: 'شرائط');

/// What is inside one box, in his words: «العلبة شريطين», «العلبة 3 شرائط»,
/// «العلبة 6 أمبولات». The number leads, the unit follows it, the unit is
/// plural from three to ten and singular otherwise.
String partsInBox(int parts, {String? form}) {
  final fluid = form != null &&
      const ['Injection', 'Ampoule', 'Vial', 'Drops', 'Eye drops']
          .contains(form);
  final one = fluid ? 'أمبولة' : 'شريط';
  final two = fluid ? 'أمبولتين' : 'شريطين';
  final many = fluid ? 'أمبولات' : 'شرائط';
  if (parts <= 1) return 'العلبة $one';
  if (parts == 2) return 'العلبة $two';
  if (parts <= 10) return 'العلبة $parts $many';
  return 'العلبة $parts $one';
}

/// A date as it goes on paper: `18/12/2026`, day first. He reads day, month,
/// year, and every printed document says it that way.
String printedDate(String raw) {
  final parts = raw.split('-');
  if (parts.length != 3) return raw;
  if (parts[0].length != 4) return raw;
  return '${parts[2]}/${parts[1]}/${parts[0]}';
}
