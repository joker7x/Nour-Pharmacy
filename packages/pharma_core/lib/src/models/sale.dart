import '../money.dart';
import '../pricing.dart';
import 'item.dart';


/// A money value as it comes back over the wire: a JSON number in pounds.
Money moneyFromJson(Object? value) {
  if (value is num) return Money((value * 100).round());
  if (value is String) return Money.tryParse(value) ?? Money.zero;
  return Money.zero;
}

/// One line of a sale, priced and settled. Immutable: a line is recomputed
/// from its inputs, never patched in place.
class SaleLine {
  const SaleLine({
    required this.id,
    required this.itemId,
    required this.name,
    required this.itemCode,
    required this.parts,
    required this.packs,
    required this.units,
    required this.salesPrice,
    required this.unitPrice,
    required this.discountBasisPoints,
    required this.subtotal,
    required this.discount,
    required this.lineTotal,
    required this.expiryDate,
    required this.costPrice,
  });

  /// Prices a line from an item and what the cashier entered.
  ///
  /// `packs` is whole boxes, `units` is loose strips, `discountBasisPoints`
  /// is the line discount in hundredths of a percent (1000 = 10%).
  factory SaleLine.price({
    required String id,
    required Item item,
    required int packs,
    int units = 0,
    int discountBasisPoints = 0,
  }) {
    if (packs < 0 || units < 0) {
      throw ArgumentError('quantity cannot be negative');
    }
    if (packs == 0 && units == 0) {
      throw ArgumentError('empty sale line');
    }
    if (!item.isDivisible && units > 0) {
      throw ArgumentError('${item.name} is sold by the pack only');
    }
    if (discountBasisPoints < 0 || discountBasisPoints > 10000) {
      throw ArgumentError('discount must be between 0 and 100%');
    }
    // Enough loose strips are a box: the count is normalised here as well as
    // in the cart, so the printed line and its total always multiply out.
    final per = item.parts < 1 ? 1 : item.parts;
    final totalStrips = packs * per + units;
    final boxes = totalStrips ~/ per;
    final loose = totalStrips % per;
    final unitPrice = stripPriceOf(item.salesPrice, per);
    final subtotal = item.salesPrice.times(boxes) + unitPrice.times(loose);
    final discount = subtotal.percent(discountBasisPoints);
    return SaleLine(
      id: id,
      itemId: item.id,
      // The name the customer reads: the Arabic one when the catalogue has it.
      // His catalogue is English in `name` and Arabic in `nameAr`, so a
      // receipt printed `OPLEX 125ML SYP` on a slip he hands over.
      name: (item.nameAr ?? '').trim().isNotEmpty
          ? item.nameAr!.trim()
          : item.name,
      itemCode: item.itemCode,
      parts: item.parts,
      packs: boxes,
      units: loose,
      salesPrice: item.salesPrice,
      unitPrice: unitPrice,
      discountBasisPoints: discountBasisPoints,
      subtotal: subtotal,
      discount: discount,
      lineTotal: subtotal - discount,
      expiryDate: item.expiryDate,
      // An uncoded sale was never bought, so it is not given a purchase price
      // it never had: the stored cost is the 80% of the price it sold at.
      costPrice: (item.itemCode.trim() == SaleLine.uncodedCode ||
              (item.nameAr ?? '').trim() == SaleLine.uncodedName ||
              item.name.trim() == SaleLine.uncodedName)
          ? Money(roundHalfAwayFromZero(
              unitPrice.piasters * SaleLine.uncodedCostPercentOfPrice, 100))
          : item.costPrice,
    );
  }

  /// The row he sells things that are not on the shelf under: «مبيعات غير
  /// مكودة». It has no purchase price of its own, so its cost follows what it
  /// sold for.
  static const String uncodedCode = 'I1';
  static const String uncodedName = 'مبيعات غير مكودة';

  /// The margin the shop keeps on an uncoded sale: 20% of the price.
  static const int uncodedCostPercentOfPrice = 80;

  /// Whether this line is the uncoded-sales row.
  bool get isUncoded =>
      itemCode.trim() == uncodedCode || name.trim() == uncodedName;

  /// What this line cost him. Every line carries the cost it was bought at,
  /// except the uncoded row: it was never bought, so it costs 80% of what it
  /// sold for and the shop keeps the other 20%.
  Money get effectiveCost {
    if (isUncoded) {
      return Money(roundHalfAwayFromZero(
          lineTotal.piasters * uncodedCostPercentOfPrice, 100));
    }
    return costPrice.times(packs) + stripsTotal(costPrice, parts, units);
  }

  final String id;
  final int itemId;
  final String name;
  final String itemCode;
  final int parts;
  final int packs;
  final int units;
  final Money salesPrice;
  final Money unitPrice;
  final int discountBasisPoints;
  final Money subtotal;
  final Money discount;
  final Money lineTotal;
  final String expiryDate;
  final Money costPrice;

  /// Strips taken off the shelf by this line.
  int get stripsSold => packs * parts + units;


  /// The line as it comes back from the server, in the same shape it went up.
  factory SaleLine.fromJson(Map<String, dynamic> json) => SaleLine(
        id: json['id'] as String? ?? '',
        itemId: (json['itemId'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '',
        itemCode: json['itemCode'] as String? ?? '',
        parts: (json['parts'] as num?)?.toInt() ?? 1,
        packs: (json['packs'] as num?)?.toInt() ?? 0,
        units: (json['units'] as num?)?.toInt() ?? 0,
        salesPrice: moneyFromJson(json['salesPrice']),
        unitPrice: moneyFromJson(json['unitPrice']),
        discountBasisPoints: json['discountPercent'] is num
            ? ((json['discountPercent'] as num) * 100).round()
            : (json['discountBasisPoints'] as num?)?.toInt() ?? 0,
        subtotal: moneyFromJson(json['subtotal']),
        discount: moneyFromJson(json['discountAmount']),
        lineTotal: moneyFromJson(json['lineTotal']),
        expiryDate: json['expiryDate'] as String? ?? '',
        costPrice: moneyFromJson(json['costPrice']),
      );

  /// Profit on the line, cost at the price it was bought for.
  Money get margin => lineTotal - effectiveCost;

  double get discountPercent => discountBasisPoints / 100;

  /// Exactly the desktop `TicketLine` shape, so the JSONB `lines` column
  /// stays readable by the existing desktop build and the sync worker.
  Map<String, dynamic> toJson() => {
        'id': id,
        'itemId': itemId,
        'name': name,
        'itemCode': itemCode,
        'parts': parts,
        'packs': packs,
        'units': units,
        'salesPrice': salesPrice.asJson,
        'unitPrice': unitPrice.asJson,
        'discountPercent': discountPercent,
        'discountAmount': discount.asJson,
        'subtotal': subtotal.asJson,
        'lineTotal': lineTotal.asJson,
        'expiryDate': expiryDate,
        'costPrice': costPrice.asJson,
      };
}

/// A completed sale ticket, mirroring `pos_tickets`.
class PosTicket {
  const PosTicket({
    required this.id,
    required this.ticketNumber,
    required this.type,
    required this.date,
    required this.time,
    required this.createdAt,
    required this.shiftId,
    required this.cashierName,
    required this.lines,
    required this.subtotal,
    required this.discount,
    required this.grandTotal,
    required this.paidAmount,
    required this.changeAmount,
    required this.paymentMethod,
    required this.status,
    this.customerName,
    this.customerPhone,
    this.deliveryAddress,
    this.deliveryFee = Money.zero,
    this.originalTicketId,
    this.rev = 1,
  });

  final String id;
  final String ticketNumber;

  /// cash | delivery | return | credit
  final String type;
  final String date;
  final String time;
  final String createdAt;
  final int shiftId;
  final String cashierName;
  final List<SaleLine> lines;
  final Money subtotal;
  final Money discount;
  final Money grandTotal;
  final Money paidAmount;
  final Money changeAmount;

  /// cash | card | credit | split
  final String paymentMethod;

  /// completed | suspended | returned
  final String status;
  final String? customerName;
  final String? customerPhone;
  final String? deliveryAddress;
  final Money deliveryFee;

  /// The ticket this return came from. Null on a sale, and null on a return
  /// written before the column existed.
  final String? originalTicketId;
  final int rev;

  /// The same ticket with one thing changed: the number, the customer, or the
  /// state after it was voided or returned.
  PosTicket copyWith({
    String? type,
    String? status,
    String? customerName,
    String? customerPhone,
    int? rev,
  }) {
    return PosTicket(
      id: id,
      ticketNumber: ticketNumber,
      type: type ?? this.type,
      date: date,
      time: time,
      createdAt: createdAt,
      shiftId: shiftId,
      cashierName: cashierName,
      lines: lines,
      subtotal: subtotal,
      discount: discount,
      grandTotal: grandTotal,
      paidAmount: paidAmount,
      changeAmount: changeAmount,
      paymentMethod: paymentMethod,
      status: status ?? this.status,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      deliveryAddress: deliveryAddress,
      deliveryFee: deliveryFee,
      originalTicketId: originalTicketId,
      rev: rev ?? this.rev,
    );
  }

  int get itemCount => lines.length;

  int get packsSold => lines.fold(0, (sum, line) => sum + line.packs);

  int get stripsSold => lines.fold(0, (sum, line) => sum + line.units);

  Money get cost =>
      lines.fold(Money.zero, (sum, line) => sum + line.effectiveCost);

  Money get profit => grandTotal - cost;


  /// The ticket as it comes back from the server.
  factory PosTicket.fromJson(Map<String, dynamic> json) => PosTicket(
        id: json['id'] as String? ?? '',
        ticketNumber: '${json['ticketNumber'] ?? ''}',
        type: json['type'] as String? ?? 'cash',
        date: json['date'] as String? ?? '',
        time: json['time'] as String? ?? '',
        createdAt: json['createdAt'] as String? ?? '',
        shiftId: (json['shiftId'] as num?)?.toInt() ?? 0,
        cashierName:
            (json['cashier'] ?? json['cashierName'] ?? '') as String,
        lines: [
          for (final line in (json['lines'] as List? ?? const []))
            if (line is Map<String, dynamic>) SaleLine.fromJson(line),
        ],
        subtotal: moneyFromJson(json['subtotal']),
        discount: moneyFromJson(json['discount']),
        grandTotal: moneyFromJson(json['grandTotal']),
        paidAmount: moneyFromJson(json['paidAmount']),
        changeAmount: moneyFromJson(json['changeAmount']),
        paymentMethod: json['paymentMethod'] as String? ?? 'cash',
        status: json['status'] as String? ?? 'completed',
        customerName: json['customerName'] as String?,
        customerPhone: json['customerPhone'] as String?,
        deliveryAddress: json['deliveryAddress'] as String?,
        deliveryFee: moneyFromJson(json['deliveryFee']),
        originalTicketId: json['originalTicketId'] as String?,
        rev: (json['rev'] as num?)?.toInt() ?? 1,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'ticketNumber': ticketNumber,
        'type': type,
        'cashier': cashierName,
        'shiftId': shiftId,
        'date': date,
        'time': time,
        'createdAt': createdAt,
        if (customerName != null) 'customerName': customerName,
        if (customerPhone != null) 'customerPhone': customerPhone,
        if (deliveryAddress != null) 'deliveryAddress': deliveryAddress,
        'deliveryFee': deliveryFee.asJson,
        'lines': lines.map((line) => line.toJson()).toList(),
        'subtotal': subtotal.asJson,
        'discount': discount.asJson,
        'grandTotal': grandTotal.asJson,
        'paidAmount': paidAmount.asJson,
        'changeAmount': changeAmount.asJson,
        'paymentMethod': paymentMethod,
        'status': status,
        'rev': rev,
      };
}
