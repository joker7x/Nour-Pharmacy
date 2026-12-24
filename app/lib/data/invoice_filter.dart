import 'package:pharma_core/pharma_core.dart';

/// The period a list of invoices covers.
///
/// [all] is the one the archive opens on: his shop has years of invoices in it,
/// and a screen that opens on the last seven days looks exactly like a screen
/// that lost them.
enum InvoicePeriod { all, today, week, month, thisMonth, custom }

/// What he is looking for in the invoices: a stretch of days, a number, a
/// state, an item, and — for supplier invoices — a supplier.
class InvoiceFilter {
  const InvoiceFilter({
    this.period = InvoicePeriod.all,
    this.from,
    this.to,
    this.query = '',
    this.status,
    this.vendorId,
    this.vendorName,
  });

  final InvoicePeriod period;

  /// The two days of a custom period, inclusive. Either may be null, and a
  /// custom period with both empty means "every day there is", never "none".
  final DateTime? from;
  final DateTime? to;

  /// An invoice number, a customer or supplier, an item name or an item code.
  final String query;

  /// completed | returned for a sale, received | returned for a purchase.
  final String? status;

  /// Only supplier invoices: whose they are.
  final int? vendorId;
  final String? vendorName;

  /// The first day of what he is looking at, as `yyyy-MM-dd`, or empty when the
  /// period has no beginning.
  String get fromIso => period == InvoicePeriod.custom
      ? (from == null ? '' : isoDay(from!))
      : isoDay(days(DateTime.now()).$1);

  /// The last day, as `yyyy-MM-dd`.
  String get toIso => period == InvoicePeriod.custom
      ? (to == null ? '' : isoDay(to!))
      : isoDay(days(DateTime.now()).$2);

  /// The first and last day it covers, at midnight. A custom period with no
  /// dates covers everything.
  (DateTime, DateTime) days(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    switch (period) {
      case InvoicePeriod.all:
        return (DateTime(2000, 1, 1), today);
      case InvoicePeriod.today:
        return (today, today);
      case InvoicePeriod.week:
        return (today.subtract(const Duration(days: 6)), today);
      case InvoicePeriod.month:
        return (today.subtract(const Duration(days: 29)), today);
      case InvoicePeriod.thisMonth:
        return (DateTime(today.year, today.month, 1), today);
      case InvoicePeriod.custom:
        final start = from ?? DateTime(2000, 1, 1);
        final end = to ?? today;
        return start.isAfter(end) ? (end, start) : (start, end);
    }
  }

  /// Which of the three things he typed this ticket matched: its number, the
  /// name on it, or an item inside it.
  InvoiceMatch matchOf(PosTicket ticket) {
    final q = query.trim();
    if (q.isEmpty) return InvoiceMatch.none;
    if (ticket.ticketNumber.contains(q)) return InvoiceMatch.number;
    if ((ticket.customerName ?? '').contains(q)) return InvoiceMatch.party;
    if (ticket.lines.any(
        (line) => line.name.contains(q) || line.itemCode.contains(q))) {
      return InvoiceMatch.item;
    }
    return InvoiceMatch.none;
  }

  InvoiceMatch matchOfPurchase(PurchaseInvoice invoice) {
    final q = query.trim();
    if (q.isEmpty) return InvoiceMatch.none;
    if (invoice.invoiceCode.contains(q)) return InvoiceMatch.number;
    if (invoice.vendorName.contains(q)) return InvoiceMatch.party;
    if (invoice.lines.any(
        (line) => line.name.contains(q) || line.itemCode.contains(q))) {
      return InvoiceMatch.item;
    }
    return InvoiceMatch.none;
  }

  bool matchesTicket(PosTicket ticket) {
    if (status != null && ticket.status != status) return false;
    final q = query.trim();
    if (q.isEmpty) return true;
    return matchOf(ticket) != InvoiceMatch.none;
  }

  bool matchesPurchase(PurchaseInvoice invoice) {
    if (status != null && invoice.status != status) return false;
    if (vendorId != null && invoice.vendorId != vendorId) return false;
    final q = query.trim();
    if (q.isEmpty) return true;
    return matchOfPurchase(invoice) != InvoiceMatch.none;
  }

  bool get isDefault =>
      period == InvoicePeriod.all &&
      query.trim().isEmpty &&
      status == null &&
      vendorId == null;

  /// How many things he narrowed by, for the chip on the filter button.
  int get narrowed {
    var count = 0;
    if (period != InvoicePeriod.all) count++;
    if (query.trim().isNotEmpty) count++;
    if (status != null) count++;
    if (vendorId != null) count++;
    return count;
  }

  /// The period as one line he can read without opening anything.
  String get periodLabel => switch (period) {
        InvoicePeriod.all => 'كل الفترات',
        InvoicePeriod.today => 'النهاردة',
        InvoicePeriod.week => 'آخر ٧ أيام',
        InvoicePeriod.month => 'آخر ٣٠ يوم',
        InvoicePeriod.thisMonth => 'الشهر ده',
        InvoicePeriod.custom => switch ((from, to)) {
            (null, null) => 'كل الفترات',
            (final f?, null) => 'من \u2066${dmy(f)}\u2069',
            (null, final t?) => 'لحد \u2066${dmy(t)}\u2069',
            (final f?, final t?) =>
              '\u2066${dmy(f)}\u2069 إلى \u2066${dmy(t)}\u2069',
          },
      };

  InvoiceFilter copyWith({
    InvoicePeriod? period,
    DateTime? from,
    DateTime? to,
    String? query,
    String? status,
    bool clearStatus = false,
    int? vendorId,
    String? vendorName,
    bool clearVendor = false,
    bool clearDays = false,
  }) =>
      InvoiceFilter(
        period: period ?? this.period,
        from: clearDays ? null : (from ?? this.from),
        to: clearDays ? null : (to ?? this.to),
        query: query ?? this.query,
        status: clearStatus ? null : (status ?? this.status),
        vendorId: clearVendor ? null : (vendorId ?? this.vendorId),
        vendorName: clearVendor ? null : (vendorName ?? this.vendorName),
      );
}

/// dd/MM/yyyy, the way every date is printed here.
String dmy(DateTime day) =>
    '${day.day.toString().padLeft(2, '0')}/'
    '${day.month.toString().padLeft(2, '0')}/${day.year}';

/// yyyy-MM-dd, the way every date is sorted here.
String isoDay(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// Whether a printed day falls inside the filter's two days.
bool dayInRange(String printed, DateTime from, DateTime to) {
  final day = parseDay(printed);
  if (day == null) return false;
  return !day.isBefore(DateTime(from.year, from.month, from.day)) &&
      !day.isAfter(DateTime(to.year, to.month, to.day));
}

DateTime? parseDay(String printed) {
  final parts = printed.split('/');
  if (parts.length != 3) return DateTime.tryParse(printed);
  final day = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final year = int.tryParse(parts[2]);
  if (day == null || month == null || year == null) return null;
  return DateTime(year, month, day);
}

/// Turns whatever he types into dd/mm/yyyy as the digits go in, so the field
/// never shows him something the app will not read back.
String maskDay(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  final capped = digits.length > 8 ? digits.substring(0, 8) : digits;
  final out = StringBuffer();
  for (var i = 0; i < capped.length; i++) {
    if (i == 2 || i == 4) out.write('/');
    out.write(capped[i]);
  }
  return out.toString();
}
