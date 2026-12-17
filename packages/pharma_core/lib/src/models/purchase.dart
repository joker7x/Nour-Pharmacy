import '../money.dart';
import '../pricing.dart';
import 'item.dart';

/// One line of a supplier invoice, mirroring the desktop `PurchaseLine`.
///
/// The five fields the pharmacist enters are: boxes, public price,
/// pharmacist price, discount percent, expiry.
class PurchaseLine {
  const PurchaseLine({
    required this.id,
    required this.itemId,
    required this.name,
    required this.itemCode,
    required this.parts,
    required this.packs,
    required this.units,
    required this.bonus,
    required this.salesPrice,
    required this.costPrice,
    required this.tradeDiscountBasisPoints,
    required this.extraDiscountBasisPoints,
    required this.tax,
    required this.lineTotal,
    required this.expiryDate,
  });

  factory PurchaseLine.price({
    required String id,
    required Item item,
    required int packs,
    int units = 0,
    int bonus = 0,
    Money? salesPrice,
    Money? costPrice,
    int tradeDiscountBasisPoints = 0,
    int extraDiscountBasisPoints = 0,
    Money tax = Money.zero,
    String? expiryDate,
  }) {
    if (packs < 0 || units < 0 || bonus < 0) {
      throw ArgumentError('quantity cannot be negative');
    }
    if (packs == 0 && units == 0 && bonus == 0) {
      throw ArgumentError('empty purchase line');
    }
    final cost = costPrice ?? item.costPrice;
    final public = salesPrice ?? item.salesPrice;
    final gross = cost.times(packs) +
        (item.parts > 1
            ? stripPriceOf(cost, item.parts).times(units)
            : Money.zero);
    final afterTrade = gross - gross.percent(tradeDiscountBasisPoints);
    final afterExtra = afterTrade - afterTrade.percent(extraDiscountBasisPoints);
    return PurchaseLine(
      id: id,
      itemId: item.id,
      name: item.name,
      itemCode: item.itemCode,
      parts: item.parts,
      packs: packs,
      units: units,
      bonus: bonus,
      salesPrice: public,
      costPrice: cost,
      tradeDiscountBasisPoints: tradeDiscountBasisPoints,
      extraDiscountBasisPoints: extraDiscountBasisPoints,
      tax: tax,
      lineTotal: afterExtra + tax,
      expiryDate: expiryDate ?? item.expiryDate,
    );
  }

  final String id;
  final int itemId;
  final String name;
  final String itemCode;
  final int parts;
  final int packs;
  final int units;
  final int bonus;
  final Money salesPrice;
  final Money costPrice;
  final int tradeDiscountBasisPoints;
  final int extraDiscountBasisPoints;
  final Money tax;
  final Money lineTotal;
  final String expiryDate;

  /// Packs that physically arrive, bonus included.
  int get packsReceived => packs + bonus;

  double get tradeDiscountPercent => tradeDiscountBasisPoints / 100;
  double get extraDiscountPercent => extraDiscountBasisPoints / 100;

  /// What the pharmacist would pay the public for this line, the number the
  /// supplier screen shows as إجمالي سعر الجمهور.
  Money get publicValue => salesPrice.times(packs);

  Map<String, dynamic> toJson() => {
        'id': id,
        'itemId': itemId,
        'name': name,
        'itemCode': itemCode,
        'parts': parts,
        'packs': packs,
        'units': units,
        'bonus': bonus,
        'salesPrice': salesPrice.asJson,
        'costPrice': costPrice.asJson,
        'tradeDiscount': tradeDiscountPercent,
        'extraDiscount': extraDiscountPercent,
        'tax': tax.asJson,
        'lineTotal': lineTotal.asJson,
        'expiryDate': expiryDate,
      };
}

/// A supplier invoice, mirroring `purchase_invoices`.
class PurchaseInvoice {
  const PurchaseInvoice({
    required this.id,
    required this.invoiceCode,
    required this.vendorId,
    required this.vendorName,
    required this.invoiceDate,
    required this.time,
    required this.lines,
    required this.subtotal,
    required this.taxTotal,
    required this.discountTotal,
    required this.grandTotal,
    required this.status,
    this.extraDiscount = Money.zero,
    this.extraCosts = Money.zero,
    this.notes,
    this.rev = 1,
  });

  final String id;
  final String invoiceCode;
  final int vendorId;
  final String vendorName;
  final String invoiceDate;
  final String time;
  final List<PurchaseLine> lines;
  final Money subtotal;
  final Money taxTotal;
  final Money discountTotal;
  final Money grandTotal;

  /// ordered | confirmed | shipped | received | returned
  final String status;
  final Money extraDiscount;
  final Money extraCosts;
  final String? notes;
  final int rev;

  int get boxes => lines.fold(0, (sum, line) => sum + line.packs);

  int get bonusBoxes => lines.fold(0, (sum, line) => sum + line.bonus);

  Money get publicTotal =>
      lines.fold(Money.zero, (sum, line) => sum + line.publicValue);

  Map<String, dynamic> toJson() => {
        'id': id,
        'invoiceCode': invoiceCode,
        'vendorId': vendorId,
        'vendorName': vendorName,
        'invoiceDate': invoiceDate,
        'time': time,
        'lines': lines.map((line) => line.toJson()).toList(),
        'subtotal': subtotal.asJson,
        'taxTotal': taxTotal.asJson,
        'discountAmount': discountTotal.asJson,
        'grandTotal': grandTotal.asJson,
        'status': status,
        'extraDiscount': extraDiscount.asJson,
        'extraCosts': extraCosts.asJson,
        if (notes != null) 'notes': notes,
        'rev': rev,
      };
}

/// A supplier, mirroring `vendors`.
class Vendor {
  const Vendor({
    required this.id,
    required this.name,
    this.shortname = '',
    this.telephone = '',
    this.type = 'supplier',
    this.address,
    this.tradeDiscountBasisPoints = 0,
    this.extraDiscountBasisPoints = 0,
    this.notes,
    this.active = true,
    this.minimumOrder = Money.zero,
    this.paymentTermsDays = 0,
  });

  final int id;
  final String name;
  final String shortname;
  final String telephone;

  /// supplier | warehouse
  final String type;
  final String? address;
  final int tradeDiscountBasisPoints;
  final int extraDiscountBasisPoints;
  final String? notes;
  final bool active;

  /// الحد الأدنى للفاتورة — not on the desktop schema, kept local until the
  /// cloud table grows the column.
  final Money minimumOrder;
  final int paymentTermsDays;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'shortname': shortname,
        'telephone': telephone,
        'type': type,
        if (address != null) 'address': address,
        'tradeDiscount': tradeDiscountBasisPoints / 100,
        'extraDiscount': extraDiscountBasisPoints / 100,
        if (notes != null) 'notes': notes,
        'active': active,
      };
}
