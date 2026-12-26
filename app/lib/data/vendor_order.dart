import 'package:pharma_core/pharma_core.dart';

/// The suppliers in the order he actually deals with them: the ones he bought
/// from in the window first, biggest first, then everyone else by name.
///
/// One place, used by the purchase screen's picker and by الموردون, so the two
/// never disagree about who comes first.
List<Vendor> orderVendorsByActivity(
    List<Vendor> vendors, Map<int, int> totals) {
  final ordered = [...vendors];
  ordered.sort((a, b) {
    final ta = totals[a.id] ?? 0;
    final tb = totals[b.id] ?? 0;
    if ((ta > 0) != (tb > 0)) return ta > 0 ? -1 : 1;
    if (ta != tb) return tb.compareTo(ta);
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });
  return ordered;
}

/// How many of them bought something in the window.
int activeVendorCount(Map<int, int> totals) =>
    totals.values.where((value) => value > 0).length;
