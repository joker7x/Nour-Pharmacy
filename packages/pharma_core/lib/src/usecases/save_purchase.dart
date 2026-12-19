import 'dart:convert';

import '../ids.dart';
import '../models/item.dart';
import '../models/purchase.dart';
import '../models/stock.dart';
import '../models/sync.dart';
import '../expiry.dart';
import '../money.dart';
import '../store/pharmacy_store.dart';
import 'save_sale.dart' show formatDate, formatTime;

/// One supplier line as the pharmacist enters it: boxes, public price,
/// pharmacist price, discount percent, expiry.
class PurchaseLineDraft {
  const PurchaseLineDraft({
    required this.item,
    required this.packs,
    this.units = 0,
    this.bonus = 0,
    this.salesPrice,
    this.costPrice,
    this.tradeDiscountBasisPoints = 0,
    this.extraDiscountBasisPoints = 0,
    this.tax = Money.zero,
    this.expiryDate,
    this.discount,
  });

  final Item item;
  final int packs;
  final int units;
  final int bonus;
  final Money? salesPrice;
  final Money? costPrice;
  final int tradeDiscountBasisPoints;
  final int extraDiscountBasisPoints;
  final Money tax;
  final String? expiryDate;

  /// The per-line discount: pounds or a percent, off each box or the line.
  final LineDiscount? discount;
}

class PurchaseRequest {
  const PurchaseRequest({
    required this.vendor,
    required this.invoiceCode,
    required this.lines,
    required this.at,
    this.status = 'received',
    this.notes,
    this.invoiceId,
    this.replace = false,
  });

  final Vendor vendor;
  final String invoiceCode;
  final List<PurchaseLineDraft> lines;
  final DateTime at;
  final String status;
  final String? notes;
  final String? invoiceId;

  /// True when he is correcting an invoice already saved under [invoiceId]:
  /// the old lines give their stock back before the new ones take theirs.
  final bool replace;
}

class SavePurchaseResult {
  const SavePurchaseResult({
    required this.invoice,
    required this.duplicate,
    required this.movements,
    required this.belowMinimum,
  });

  final PurchaseInvoice invoice;
  final bool duplicate;
  final List<StockMovement> movements;

  /// True when the invoice is under the supplier's minimum order. The invoice
  /// is still saved; the screen warns.
  final bool belowMinimum;
}

/// Saves a supplier invoice and receives its stock in one step, the way the
/// desktop build does: every invoice is recorded as received immediately.
class SavePurchase {
  SavePurchase({
    required this.store,
    IdGenerator? ids,
    DateTime Function()? clock,
  })  : ids = ids ?? UlidGenerator(),
        clock = clock ?? DateTime.now;

  final PharmacyStore store;
  final IdGenerator ids;
  final DateTime Function() clock;

  Future<SavePurchaseResult> call(PurchaseRequest request) async {
    if (request.lines.isEmpty) {
      throw ArgumentError('an invoice needs a line');
    }

    final lines = <PurchaseLine>[];
    for (final draft in request.lines) {
      final current = await store.itemById(draft.item.id) ?? draft.item;
      lines.add(PurchaseLine.price(
        id: ids.next(),
        item: current,
        packs: draft.packs,
        units: draft.units,
        bonus: draft.bonus,
        salesPrice: draft.salesPrice,
        costPrice: draft.costPrice,
        tradeDiscountBasisPoints: draft.tradeDiscountBasisPoints,
        extraDiscountBasisPoints: draft.extraDiscountBasisPoints,
        tax: draft.tax,
        expiryDate: draft.expiryDate,
        discount: draft.discount,
      ));
    }

    final subtotal = lines.fold(
        Money.zero, (Money sum, PurchaseLine line) => sum + line.lineTotal);
    final tax = lines.fold(
        Money.zero, (Money sum, PurchaseLine line) => sum + line.tax);
    final lineDiscounts = lines.fold(Money.zero,
        (Money sum, PurchaseLine line) => sum + line.discountAmount);
    final invoice = PurchaseInvoice(
      id: request.invoiceId ?? ids.next(),
      invoiceCode: request.invoiceCode,
      vendorId: request.vendor.id,
      vendorName: request.vendor.name,
      invoiceDate: formatDate(request.at),
      time: formatTime(request.at),
      lines: lines,
      subtotal: subtotal,
      taxTotal: tax,
      discountTotal: lineDiscounts,
      grandTotal: subtotal,
      status: request.status,
      notes: request.notes,
    );

    final belowMinimum = invoice.grandTotal < request.vendor.minimumOrder;

    if (request.replace) {
      final previous = await store.purchaseById(invoice.id);
      if (previous != null) {
        final at0 = request.at.toIso8601String();
        final backMovements = <StockMovement>[];
        final backDeltas = <StockDelta>[];
        for (final line in previous.lines) {
          backMovements.add(StockMovement(
            id: ids.next(),
            itemId: line.itemId,
            refType: 'purchase_edit',
            refId: previous.id,
            packsDelta: -line.packsReceived,
            unitsDelta: -line.units,
            at: at0,
            reason: 'تعديل فاتورة مورد ${previous.invoiceCode}',
          ));
          backDeltas.add(StockDelta(
            itemId: line.itemId,
            packsDelta: -line.packsReceived,
            unitsDelta: -line.units,
          ));
        }
        await store.recordStockMovements(backMovements);
        await store.applyStockDeltas(backDeltas);
      }
    }

    final inserted =
        request.replace ? true : await store.insertPurchaseIfAbsent(invoice);
    if (!inserted) {
      return SavePurchaseResult(
        invoice: invoice,
        duplicate: true,
        movements: const [],
        belowMinimum: belowMinimum,
      );
    }

    final at = request.at.toIso8601String();
    final movements = <StockMovement>[];
    final deltas = <StockDelta>[];
    for (final line in lines) {
      movements.add(StockMovement(
        id: ids.next(),
        itemId: line.itemId,
        refType: 'purchase',
        refId: invoice.id,
        packsDelta: line.packsReceived,
        unitsDelta: line.units,
        at: at,
        reason: 'فاتورة مورد ${invoice.invoiceCode}',
      ));
      deltas.add(StockDelta(
        itemId: line.itemId,
        packsDelta: line.packsReceived,
        unitsDelta: line.units,
        newSalesPrice: line.salesPrice,
        newCostPrice: line.costPrice,
        newExpiryDate:
            line.expiryDate.isEmpty ? null : expiryAsDate(line.expiryDate),
      ));
    }
    await store.recordStockMovements(movements);
    await store.applyStockDeltas(deltas);
    if (request.replace) await store.savePurchase(invoice);

    await store.enqueue(SyncOutboxEntry(
      id: 0,
      entity: SyncEntity.purchase,
      entityId: invoice.id,
      action: SyncAction.upsert,
      payload: jsonEncode(invoice.toJson()),
      createdAt: at,
      rev: invoice.rev,
    ));
    for (final line in lines) {
      final item = await store.itemById(line.itemId);
      if (item == null) continue;
      await store.enqueue(SyncOutboxEntry(
        id: 0,
        entity: SyncEntity.item,
        entityId: item.id.toString(),
        action: SyncAction.upsert,
        payload: jsonEncode(item.toJson()),
        createdAt: at,
        rev: item.rev,
      ));
    }

    return SavePurchaseResult(
      invoice: invoice,
      duplicate: false,
      movements: movements,
      belowMinimum: belowMinimum,
    );
  }
}
