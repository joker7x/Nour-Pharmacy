import '../models/sale.dart';
import '../money.dart';
import 'save_sale.dart';

/// A cart priced before it is saved, so the screen shows exactly what the
/// ticket will say. Uses the same [SaleLine.price] the save path uses.
class SaleQuote {
  const SaleQuote({
    required this.lines,
    required this.subtotal,
    required this.discount,
    required this.grandTotal,
  });

  factory SaleQuote.of(List<SaleLineDraft> drafts) {
    final lines = <SaleLine>[];
    for (var i = 0; i < drafts.length; i++) {
      final draft = drafts[i];
      lines.add(SaleLine.price(
        id: 'quote-$i',
        item: draft.item,
        packs: draft.packs,
        units: draft.units,
        discountBasisPoints: draft.discountBasisPoints,
      ));
    }
    final subtotal =
        lines.fold(Money.zero, (Money sum, SaleLine line) => sum + line.subtotal);
    final discount =
        lines.fold(Money.zero, (Money sum, SaleLine line) => sum + line.discount);
    return SaleQuote(
      lines: lines,
      subtotal: subtotal,
      discount: discount,
      grandTotal: subtotal - discount,
    );
  }

  final List<SaleLine> lines;
  final Money subtotal;
  final Money discount;
  final Money grandTotal;

  bool get isEmpty => lines.isEmpty;
  int get itemCount => lines.length;
}
