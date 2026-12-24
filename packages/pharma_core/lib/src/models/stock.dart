import '../money.dart';

/// One append-only movement of stock. `items.stock_packs` is a cache of this
/// ledger, never the truth: the ledger is what makes a replayed sale a no-op
/// instead of a double deduction.
class StockMovement {
  const StockMovement({
    required this.id,
    required this.itemId,
    required this.refType,
    required this.refId,
    required this.packsDelta,
    required this.unitsDelta,
    required this.at,
    this.reason = '',
  });

  final String id;
  final int itemId;

  /// sale | purchase | purchase_return | sale_return | adjust | open
  final String refType;
  final String refId;
  final int packsDelta;
  final int unitsDelta;
  final String at;
  final String reason;

  String get key => '$refType:$refId:$itemId';

  Map<String, dynamic> toJson() => {
        'id': id,
        'itemId': itemId,
        'refType': refType,
        'refId': refId,
        'packsDelta': packsDelta,
        'unitsDelta': unitsDelta,
        'at': at,
        'reason': reason,
      };
}

/// A change to an item's cached stock, applied in one transaction with the
/// movements that justify it.
///
/// The store applies this against the item's total strips and re-splits it
/// into packs and loose strips, so selling 3 strips out of a sealed pack
/// leaves 11 packs + 7 strips instead of a negative strip count.
class StockDelta {
  const StockDelta({
    required this.itemId,
    required this.packsDelta,
    required this.unitsDelta,
    this.newSalesPrice,
    this.newCostPrice,
    this.newExpiryDate,
  });

  final int itemId;
  final int packsDelta;
  final int unitsDelta;
  final Money? newSalesPrice;
  final Money? newCostPrice;
  final String? newExpiryDate;
}
