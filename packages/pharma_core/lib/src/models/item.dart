import '../money.dart';

/// A stock item, mirroring the `items` table on Neon column for column.
class Item {
  const Item({
    required this.id,
    required this.itemCode,
    required this.name,
    this.commercialName,
    this.activeSubstance,
    this.hidden = false,
    this.category,
    this.form,
    this.shelfLocation,
    this.parts = 1,
    required this.salesPrice,
    required this.costPrice,
    this.stockPacks = 0,
    this.stockUnits = 0,
    this.minStockAlert = 10,
    this.expiryDate = '',
    this.updatedAt = '',
    this.rev = 1,
  });

  final int id;
  final String itemCode;
  final String name;
  final String? commercialName;
  final String? activeSubstance;

  /// Hidden from the shelf and from selling, never deleted: old invoices and
  /// tickets keep pointing at it.
  final bool hidden;
  final String? category;
  final String? form;
  final String? shelfLocation;

  /// Strips per pack. 1 means the item is not divisible.
  final int parts;

  /// سعر الجمهور للعلبة
  final Money salesPrice;

  /// سعر الصيدلي للعلبة
  final Money costPrice;

  final int stockPacks;
  final int stockUnits;
  final int minStockAlert;
  final String expiryDate;
  final String updatedAt;
  final int rev;

  bool get isDivisible => parts > 1;

  /// Total strips on hand, the only unit stock is ever compared in.
  int get stripsOnHand => stockPacks * parts + stockUnits;

  /// Whether the item needs reordering, compared in strips so a half-used
  /// pack counts as stock.
  bool get isBelowMin => stripsOnHand < minStockAlert * parts;

  /// Strips left after taking [packs] packs and [units] strips.
  int stripsAfter(int packs, int units) => stripsOnHand - (packs * parts + units);

  Item copyWith({
    int? id,
    String? itemCode,
    String? name,
    String? commercialName,
    String? activeSubstance,
    bool? hidden,
    String? category,
    String? form,
    String? shelfLocation,
    int? parts,
    Money? salesPrice,
    Money? costPrice,
    int? stockPacks,
    int? stockUnits,
    int? minStockAlert,
    String? expiryDate,
    String? updatedAt,
    int? rev,
  }) {
    return Item(
      id: id ?? this.id,
      itemCode: itemCode ?? this.itemCode,
      name: name ?? this.name,
      commercialName: commercialName ?? this.commercialName,
      activeSubstance: activeSubstance ?? this.activeSubstance,
      hidden: hidden ?? this.hidden,
      category: category ?? this.category,
      form: form ?? this.form,
      shelfLocation: shelfLocation ?? this.shelfLocation,
      parts: parts ?? this.parts,
      salesPrice: salesPrice ?? this.salesPrice,
      costPrice: costPrice ?? this.costPrice,
      stockPacks: stockPacks ?? this.stockPacks,
      stockUnits: stockUnits ?? this.stockUnits,
      minStockAlert: minStockAlert ?? this.minStockAlert,
      expiryDate: expiryDate ?? this.expiryDate,
      updatedAt: updatedAt ?? this.updatedAt,
      rev: rev ?? this.rev,
    );
  }

  /// Same keys as the desktop `Item` type, so the JSON that reaches Postgres
  /// needs no translation layer.
  Map<String, dynamic> toJson() => {
        'id': id,
        'itemCode': itemCode,
        'name': name,
        if (commercialName != null) 'commercialName': commercialName,
        if (activeSubstance != null) 'activeSubstance': activeSubstance,
        'hidden': hidden,
        if (category != null) 'category': category,
        if (form != null) 'form': form,
        if (shelfLocation != null) 'shelfLocation': shelfLocation,
        'parts': parts,
        'salesPrice': salesPrice.asJson,
        'costPrice': costPrice.asJson,
        'stockPacks': stockPacks,
        'stockUnits': stockUnits,
        'minStockAlert': minStockAlert,
        'expiryDate': expiryDate,
        'updatedAt': updatedAt,
        'rev': rev,
      };

  @override
  String toString() => 'Item($id, $name, $salesPrice)';
}
