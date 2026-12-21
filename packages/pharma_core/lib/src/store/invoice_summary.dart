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

/// A day typed the way he says it (`14/3`, `14/03`, `14/03/2026`) as the
/// `yyyy-MM-dd` the rows are stored by, for a LIKE, or null when what he typed
/// is not a date at all.
String? isoDayPattern(String query) {
  final text = query.trim();
  final parts = text.split(RegExp(r'[/\-.]'));
  if (parts.length < 2 || parts.length > 3) return null;
  final day = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  if (day == null || month == null) return null;
  if (day < 1 || day > 31 || month < 1 || month > 12) return null;
  String two(int v) => v.toString().padLeft(2, '0');
  if (parts.length == 2) return '%-${two(month)}-${two(day)}%';
  final year = int.tryParse(parts[2]);
  if (year == null) return null;
  final full = year < 100 ? 2000 + year : year;
  return '$full-${two(month)}-${two(day)}';
}
