import '../money.dart';
import 'sale.dart' show moneyFromJson;
import '../pricing.dart';
import 'item.dart';

/// The discount on one supplier line, the way he writes it on the invoice:
/// a number that is either pounds or a percent, taken either off each box or
/// off the whole line. Per box is the default because that is how the
/// suppliers' invoices read.
class LineDiscount {
  const LineDiscount({
    required this.cents,
    this.isPercent = false,
    this.perBox = true,
  });

  static const LineDiscount none = LineDiscount(cents: 0);

  /// Piasters when [isPercent] is false, hundredths of a percent when it is
  /// true, so one integer carries both shapes.
  final int cents;
  final bool isPercent;
  final bool perBox;

  bool get isEmpty => cents == 0;
  bool get isNotEmpty => cents != 0;

  /// `5.00` for pounds, `7.5` for a percent.
  String get plain {
    final text = Money(cents).plain;
    if (!isPercent) return text;
    return text.endsWith('.00') ? text.substring(0, text.length - 3) : text;
  }

  /// What comes off this line: per box multiplies by the boxes bought, per
  /// line is the number itself. A percent is taken off the box value or the
  /// whole line, whichever he chose.
  Money deduction({
    required Money gross,
    required Money boxGross,
    required int packs,
  }) {
    if (isEmpty) return Money.zero;
    if (isPercent) {
      final base = perBox ? boxGross : gross;
      return base.percent(cents);
    }
    return perBox ? Money(cents * packs) : Money(cents);
  }

  Map<String, dynamic> toJson() => {
        'value': cents,
        'percent': isPercent,
        'perBox': perBox,
      };

  static LineDiscount? fromJson(Object? json) {
    if (json is! Map) return null;
    final value = (json['value'] as num?)?.round() ?? 0;
    if (value == 0) return null;
    return LineDiscount(
      cents: value,
      isPercent: json['percent'] == true,
      perBox: json['perBox'] != false,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LineDiscount &&
      other.cents == cents &&
      other.isPercent == isPercent &&
      other.perBox == perBox;

  @override
  int get hashCode => Object.hash(cents, isPercent, perBox);

  @override
  String toString() => '$plain${isPercent ? '%' : ''}${perBox ? '/box' : '/line'}';
}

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
    this.discount,
    Money? discountAmount,
    Money? grossValue,
  })  : discountAmount = discountAmount ?? Money.zero,
        grossValue = grossValue ?? Money.zero;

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
    LineDiscount? discount,
  }) {
    if (packs < 0 || units < 0 || bonus < 0) {
      throw ArgumentError('quantity cannot be negative');
    }
    if (packs == 0 && units == 0 && bonus == 0) {
      throw ArgumentError('empty purchase line');
    }
    final cost = costPrice ?? item.costPrice;
    final public = salesPrice ?? item.salesPrice;
    final boxGross = cost.times(packs);
    final gross = boxGross + stripsTotal(cost, item.parts, units);
    final afterTrade = gross - gross.percent(tradeDiscountBasisPoints);
    final line = (discount == null || discount.isEmpty) ? null : discount;
    // A percent off each box is rounded on the box itself, and the line is
    // that price times the boxes: the two numbers he reads on the line have to
    // multiply out to the line total, because he checks them in his head.
    final boxAfter = (line != null && line.isPercent && line.perBox && units == 0)
        ? (cost - cost.percent(line.cents)).clampZero()
        : null;
    final off = boxAfter != null
        ? (boxGross - boxAfter.times(packs)).clampZero()
        : line == null
            ? Money.zero
            : line.deduction(gross: gross, boxGross: boxGross, packs: packs);
    final afterLine =
        boxAfter != null ? boxAfter.times(packs) : afterTrade - off;
    final afterExtra =
        afterLine - afterLine.percent(extraDiscountBasisPoints);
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
      discount: line,
      discountAmount: off,
      grossValue: gross,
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

  /// The discount he typed on this line, and the exact money it took off.
  final LineDiscount? discount;
  final Money discountAmount;

  /// The line before any discount, the number the invoice adds up from.
  final Money grossValue;


  /// The line as it comes back from the server.
  factory PurchaseLine.fromJson(Map<String, dynamic> json) => PurchaseLine(
        id: json['id'] as String? ?? '',
        itemId: (json['itemId'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '',
        itemCode: json['itemCode'] as String? ?? '',
        parts: (json['parts'] as num?)?.toInt() ?? 1,
        packs: (json['packs'] as num?)?.toInt() ?? 0,
        units: (json['units'] as num?)?.toInt() ?? 0,
        bonus: (json['bonus'] as num?)?.toInt() ?? 0,
        salesPrice: moneyFromJson(json['salesPrice']),
        costPrice: moneyFromJson(json['costPrice']),
        tradeDiscountBasisPoints: json['tradeDiscount'] is num
            ? ((json['tradeDiscount'] as num) * 100).round()
            : 0,
        extraDiscountBasisPoints: json['extraDiscount'] is num
            ? ((json['extraDiscount'] as num) * 100).round()
            : 0,
        tax: moneyFromJson(json['tax']),
        lineTotal: moneyFromJson(json['lineTotal']),
        expiryDate: json['expiryDate'] as String? ?? '',
        discount: LineDiscount.fromJson(json['discount']),
        discountAmount: moneyFromJson(json['discountAmount']),
        grossValue: moneyFromJson(json['gross']),
      );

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
        'gross': grossValue.asJson,
        'discount': discount?.toJson(),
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

  /// The same invoice with one thing changed: the lines after he corrected
  /// it, or the state after it was voided.
  PurchaseInvoice copyWith({
    String? invoiceCode,
    int? vendorId,
    String? vendorName,
    List<PurchaseLine>? lines,
    Money? subtotal,
    Money? taxTotal,
    Money? discountTotal,
    Money? grandTotal,
    String? status,
    String? notes,
    int? rev,
  }) {
    return PurchaseInvoice(
      id: id,
      invoiceCode: invoiceCode ?? this.invoiceCode,
      vendorId: vendorId ?? this.vendorId,
      vendorName: vendorName ?? this.vendorName,
      invoiceDate: invoiceDate,
      time: time,
      lines: lines ?? this.lines,
      subtotal: subtotal ?? this.subtotal,
      taxTotal: taxTotal ?? this.taxTotal,
      discountTotal: discountTotal ?? this.discountTotal,
      grandTotal: grandTotal ?? this.grandTotal,
      status: status ?? this.status,
      extraDiscount: extraDiscount,
      extraCosts: extraCosts,
      notes: notes ?? this.notes,
      rev: rev ?? this.rev,
    );
  }

  int get boxes => lines.fold(0, (sum, line) => sum + line.packs);

  int get bonusBoxes => lines.fold(0, (sum, line) => sum + line.bonus);

  Money get publicTotal =>
      lines.fold(Money.zero, (sum, line) => sum + line.publicValue);


  /// The invoice as it comes back from the server.
  factory PurchaseInvoice.fromJson(Map<String, dynamic> json) =>
      PurchaseInvoice(
        id: json['id'] as String? ?? '',
        invoiceCode: '${json['invoiceCode'] ?? ''}',
        vendorId: (json['vendorId'] as num?)?.toInt() ?? 0,
        vendorName: json['vendorName'] as String? ?? '',
        invoiceDate: json['invoiceDate'] as String? ?? '',
        time: json['time'] as String? ?? '',
        lines: [
          for (final line in (json['lines'] as List? ?? const []))
            if (line is Map<String, dynamic>) PurchaseLine.fromJson(line),
        ],
        subtotal: moneyFromJson(json['subtotal']),
        taxTotal: moneyFromJson(json['taxTotal']),
        discountTotal: moneyFromJson(json['discountAmount']),
        grandTotal: moneyFromJson(json['grandTotal']),
        status: json['status'] as String? ?? 'received',
        extraDiscount: moneyFromJson(json['extraDiscount']),
        extraCosts: moneyFromJson(json['extraCosts']),
        notes: json['notes'] as String?,
        rev: (json['rev'] as num?)?.toInt() ?? 1,
      );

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
