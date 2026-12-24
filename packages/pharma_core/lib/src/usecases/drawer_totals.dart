import '../money.dart';
import '../models/expense.dart';

/// The kind a cash-in line carries. The drawer row is an `expenses` row like
/// any other, because that table is already the day's cash out of the till and
/// is already in every total; this kind is what tells the two directions apart
/// so nothing has to guess from a sign.
const String kDrawerInKind = 'drawer_in';

/// One day's cash into the drawer and out of it, split by direction.
///
/// A line he writes is one line: the name, the amount, and whether it went in
/// or out. Adding them together with a sign would give a net that matches no
/// list he can see on the page, so they are kept apart here and added in the
/// direction they were written.
class DrawerTotals {
  const DrawerTotals({required this.inCash, required this.outCash});

  final Money inCash;
  final Money outCash;

  static bool isIn(Expense expense) => expense.kind == kDrawerInKind;

  factory DrawerTotals.of(Iterable<Expense> expenses) {
    var inCash = Money.zero;
    var outCash = Money.zero;
    for (final expense in expenses) {
      if (isIn(expense)) {
        inCash = inCash + expense.amount;
      } else {
        outCash = outCash + expense.amount;
      }
    }
    return DrawerTotals(inCash: inCash, outCash: outCash);
  }

  /// What the drawer holds after the day, from where it opened.
  Money drawerFrom(Money opening, Money cashSales, Money returns) =>
      opening + cashSales - returns + inCash - outCash;
}
