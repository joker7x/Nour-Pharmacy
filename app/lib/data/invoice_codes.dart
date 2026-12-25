import 'package:pharma_core/pharma_core.dart';

/// The supplier invoice that already carries this number, if there is one.
///
/// The app used to accept a duplicate number in silence, so two invoices with
/// one number sat in the archive and nothing on any screen said which was
/// which. It is a warning now, not a block: he confirms once and it goes in.
Future<PurchaseInvoice?> invoiceWithCode(
  PharmacyStore store,
  String code, {
  String? exceptId,
}) async {
  final wanted = code.trim();
  if (wanted.isEmpty || wanted == '-') return null;
  final rows = await store.purchasesBetween('2000-01-01', '2100-01-01');
  for (final invoice in rows) {
    if (invoice.id == exceptId) continue;
    if (invoice.invoiceCode.trim() == wanted) return invoice;
  }
  return null;
}
