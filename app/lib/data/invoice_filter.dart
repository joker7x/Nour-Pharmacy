import 'package:pharma_core/pharma_core.dart';

/// The period a list of invoices covers.
enum InvoicePeriod { today, week, month, custom }

/// What he is looking for in the invoices: a stretch of days, a number, a
/// state, an item, and — for supplier invoices — a supplier.
class InvoiceFilter {
  const InvoiceFilter({
    this.period = InvoicePeriod.week,
    this.from,
    this.to,
    this.query = '',
    this.status,
    this.vendorId,
    this.vendorName,
  });

  final InvoicePeriod period;

  /// The two days of a custom period, inclusive.
  final DateTime? from;
  final DateTime? to;

  /// An invoice number, an item name, or an item's code.
  final String query;

  /// completed | returned for a sale, received | returned for a purchase.
  final String? status;

  /// Only supplier invoices: whose they are.
  final int? vendorId;
  final String? vendorName;

  /// The first and last day it covers, at midnight.
  (DateTime, DateTime) days(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    switch (period) {
      case InvoicePeriod.today:
        return (today, today);
      case InvoicePeriod.week:
        return (today.subtract(const Duration(days: 6)), today);
      case InvoicePeriod.month:
        return (today.subtract(const Duration(days: 29)), today);
      case InvoicePeriod.custom:
        final start = from ?? today;
        final end = to ?? today;
        return start.isAfter(end) ? (end, start) : (start, end);
    }
  }

  bool matchesTicket(PosTicket ticket) {
    if (status != null && ticket.status != status) return false;
    final q = query.trim();
    if (q.isEmpty) return true;
    if (ticket.ticketNumber.contains(q)) return true;
    return ticket.lines.any(
        (line) => line.name.contains(q) || line.itemCode.contains(q));
  }

  bool matchesPurchase(PurchaseInvoice invoice) {
    if (status != null && invoice.status != status) return false;
    if (vendorId != null && invoice.vendorId != vendorId) return false;
    final q = query.trim();
    if (q.isEmpty) return true;
    if (invoice.invoiceCode.contains(q)) return true;
    if (invoice.vendorName.contains(q)) return true;
    return invoice.lines.any(
        (line) => line.name.contains(q) || line.itemCode.contains(q));
  }

  bool get isDefault =>
      period == InvoicePeriod.week &&
      query.trim().isEmpty &&
      status == null &&
      vendorId == null;

  /// How many things he narrowed by, for the chip on the filter button.
  int get narrowed {
    var count = 0;
    if (period != InvoicePeriod.week) count++;
    if (query.trim().isNotEmpty) count++;
    if (status != null) count++;
    if (vendorId != null) count++;
    return count;
  }

  String get periodLabel => switch (period) {
        InvoicePeriod.today => 'النهاردة',
        InvoicePeriod.week => 'آخر ٧ أيام',
        InvoicePeriod.month => 'آخر ٣٠ يوم',
        InvoicePeriod.custom =>
          '${from == null ? '' : dmy(from!)}${to == null ? '' : ' — ${dmy(to!)}'}',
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
  }) =>
      InvoiceFilter(
        period: period ?? this.period,
        from: from ?? this.from,
        to: to ?? this.to,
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
