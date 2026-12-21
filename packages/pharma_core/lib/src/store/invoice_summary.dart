import '../money.dart';

/// What a filter covers, without carrying the rows: how many invoices and what
/// they come to. The header of every archive reads this, so a screen that shows
/// twenty rows still tells him the truth about forty-nine thousand.
class InvoiceSummary {
  const InvoiceSummary(this.count, this.total);

  final int count;
  final Money total;

  static const InvoiceSummary empty = InvoiceSummary(0, Money.zero);
}

/// Why a row is in a search result, so the list can say which of the three
/// things he typed matched: the number, the name on the invoice, or an item
/// inside it.
enum InvoiceMatch { none, number, party, item }
