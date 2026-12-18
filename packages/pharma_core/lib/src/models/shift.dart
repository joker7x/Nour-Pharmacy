import '../money.dart';

/// One closed shift: what the drawer should have held, what was counted, and
/// the difference between them. Written once, at closing, and never edited.
class Shift {
  const Shift({
    required this.id,
    required this.number,
    required this.date,
    required this.openedAt,
    required this.closedAt,
    required this.cashierName,
    required this.sales,
    required this.returns,
    required this.expenses,
    required this.expected,
    required this.counted,
    this.rev = 1,
  });

  final String id;
  final int number;
  final String date;
  final String openedAt;
  final String closedAt;
  final String cashierName;
  final Money sales;
  final Money returns;
  final Money expenses;
  final Money expected;
  final Money counted;
  final int rev;

  Money get difference => counted - expected;

  Map<String, dynamic> toJson() => {
        'id': id,
        'shiftNumber': number,
        'date': date,
        'startTime': openedAt,
        'endTime': closedAt,
        'cashier': cashierName,
        'sales': sales.asJson,
        'returns': returns.asJson,
        'expenses': expenses.asJson,
        'expected': expected.asJson,
        'counted': counted.asJson,
        'difference': difference.asJson,
        'rev': rev,
      };
}
