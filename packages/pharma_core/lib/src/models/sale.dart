import '../money.dart';
import '../pricing.dart';
import 'item.dart';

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
      costPrice: item.costPrice,
    );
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

  /// Profit on the line, cost at the price it was bought for.
  Money get margin =>
      lineTotal - costPrice.times(packs) - stripsTotal(costPrice, parts, units);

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

  Money get cost => lines.fold(
      Money.zero,
      (sum, line) =>
          sum +
          line.costPrice.times(line.packs) +
          stripsTotal(line.costPrice, line.parts, line.units));

  Money get profit => grandTotal - cost;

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
