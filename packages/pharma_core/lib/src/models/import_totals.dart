import '../money.dart';

/// What the tables hold, counted after an import. These are the numbers the
/// import is checked against, read from the database itself and not from the
/// file that was read into it.
class ImportTotals {
  const ImportTotals({
    required this.vendors,
    required this.tickets,
    required this.purchases,
    required this.salesCashTotal,
    required this.purchaseTotal,
  });

  final int vendors;
  final int tickets;
  final int purchases;

  /// Every cash ticket's grand total, as it was saved.
  final Money salesCashTotal;

  /// Every supplier invoice's grand total, as it was saved.
  final Money purchaseTotal;
}
