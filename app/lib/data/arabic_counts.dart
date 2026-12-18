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
const Counted kSuppliers = Counted(one: 'مورد', two: 'موردين', many: 'موردين');
const Counted kCustomers = Counted(one: 'عميل', two: 'عميلين', many: 'عملاء');
const Counted kDays = Counted(one: 'يوم', two: 'يومين', many: 'أيام');
const Counted kStrips = Counted(one: 'شريط', two: 'شريطين', many: 'شرائط');
