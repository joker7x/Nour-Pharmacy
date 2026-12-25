import '../money.dart';

/// A stock item, mirroring the `items` table on Neon column for column.
class Item {
  const Item({
    required this.id,
    required this.itemCode,
    required this.name,
    this.commercialName,
    this.activeSubstance,
    this.barcodes = const [],
    this.nameAr,
    this.englishName,
    this.company,
    this.matchState,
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

  /// Every barcode that is on the box, in the order the catalog lists them.
  /// Empty means the item has no barcode: it is never filled in with the item
  /// code, and never made up. Every one of them resolves to this item on a
  /// scan.
  final List<String> barcodes;

  /// The Arabic name, when the catalog carries one.
  final String? nameAr;

  /// The first barcode, for the screens that print one.
  String? get barcode => barcodes.isEmpty ? null : barcodes.first;

  /// The English name printed on the box, when the list carries it.
  final String? englishName;

  /// The maker, as the list spells it.
  final String? company;

  /// How this row was tied to the shop's own list: باركود, اسم, or one of the
  /// rows that still need a look (راجع الاسم، راجع الجرعة، راجع الباركود،
  /// راجع عدد العلبة، مش متطابق). Kept as the list states it, never smoothed
  /// into "matched".
  final String? matchState;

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
    List<String>? barcodes,
    String? nameAr,
    String? englishName,
    String? company,
    String? matchState,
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
      barcodes: barcodes ?? this.barcodes,
      nameAr: nameAr ?? this.nameAr,
      englishName: englishName ?? this.englishName,
      company: company ?? this.company,
      matchState: matchState ?? this.matchState,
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
        if (barcodes.isNotEmpty) 'barcodes': barcodes,
        if (nameAr != null) 'nameAr': nameAr,
        if (englishName != null) 'englishName': englishName,
        if (company != null) 'company': company,
        if (matchState != null) 'matchState': matchState,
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

  /// The same item back, from the JSON the server holds. The catalogue is
  /// pulled once and versioned, so this is the way an item returns to a phone
  /// that was wiped.
  factory Item.fromJson(Map<String, dynamic> json) => Item(
        id: (json['id'] as num).toInt(),
        itemCode: json['itemCode'] as String? ?? '',
        name: json['name'] as String? ?? '',
        commercialName: json['commercialName'] as String?,
        activeSubstance: json['activeSubstance'] as String?,
        barcodes:
            (json['barcodes'] as List?)?.map((b) => b.toString()).toList() ??
                const [],
        nameAr: json['nameAr'] as String?,
        englishName: json['englishName'] as String?,
        company: json['company'] as String?,
        matchState: json['matchState'] as String?,
        hidden: json['hidden'] as bool? ?? false,
        category: json['category'] as String?,
        form: json['form'] as String?,
        shelfLocation: json['shelfLocation'] as String?,
        parts: (json['parts'] as num?)?.toInt() ?? 1,
        salesPrice: Money.parse('${json['salesPrice']}'),
        costPrice: Money.parse('${json['costPrice']}'),
        stockPacks: (json['stockPacks'] as num?)?.toInt() ?? 0,
        stockUnits: (json['stockUnits'] as num?)?.toInt() ?? 0,
        minStockAlert: (json['minStockAlert'] as num?)?.toInt() ?? 10,
        expiryDate: json['expiryDate'] as String? ?? '',
        updatedAt: json['updatedAt'] as String? ?? '',
        rev: (json['rev'] as num?)?.toInt() ?? 1,
      );

  @override
  String toString() => 'Item($id, $name, $salesPrice)';
}
