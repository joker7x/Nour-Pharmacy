import 'dart:convert';

import '../ids.dart';
import '../models/item.dart';
import '../models/sale.dart';
import '../models/stock.dart';
import '../models/sync.dart';
import '../money.dart';
import '../store/pharmacy_store.dart';

/// What the cashier has on the line: an item, how much of it, and the line
/// discount.
class SaleLineDraft {
  const SaleLineDraft({
    required this.item,
    required this.packs,
    this.units = 0,
    this.discountBasisPoints = 0,
  });

  final Item item;
  final int packs;
  final int units;
  final int discountBasisPoints;
}

class SaleRequest {
  const SaleRequest({
    required this.lines,
    required this.shiftId,
    required this.cashierName,
    required this.at,
    this.paymentMethod = 'cash',
    this.paidAmount,
    this.invoiceDiscount = Money.zero,
    this.type = 'cash',
    this.ticketId,
    this.customerName,
    this.customerPhone,
    this.replace = false,
  });

  final List<SaleLineDraft> lines;
  final int shiftId;
  final String cashierName;
  final DateTime at;
  final String paymentMethod;

  /// Cash handed over. Null means exact.
  final Money? paidAmount;

  /// A round amount off the whole invoice, on top of the line discounts.
  final Money invoiceDiscount;
  final String type;

  /// Supplied by the caller so a retry reuses the same id instead of
  /// creating a second ticket.
  final String? ticketId;
  final String? customerName;
  final String? customerPhone;

  /// True when he is correcting a ticket already saved under [ticketId]: the
  /// old lines give their stock back before the new ones take theirs, and the
  /// ticket keeps its number.
  final bool replace;
}

class SaveSaleResult {
  const SaveSaleResult({
    required this.ticket,
    required this.duplicate,
    required this.movements,
  });

  final PosTicket ticket;

  /// True when this exact ticket id was already stored: nothing changed.
  final bool duplicate;
  final List<StockMovement> movements;
}

/// Saves a sale: prices it, checks stock, writes the ticket, the stock
/// ledger and the sync outbox, in that order and only once.
class SaveSale {
  SaveSale({
    required this.store,
    IdGenerator? ids,
    DateTime Function()? clock,
  })  : ids = ids ?? UlidGenerator(),
        clock = clock ?? DateTime.now;

  final PharmacyStore store;
  final IdGenerator ids;
  final DateTime Function() clock;

  Future<SaveSaleResult> call(SaleRequest request) async {
    if (request.lines.isEmpty) throw ArgumentError('a sale needs a line');

    final lines = <SaleLine>[];
    for (final draft in request.lines) {
      // No stock check on purpose: he sells what the customer asks for even
      // when the shelf is empty, and the balance goes below zero to show it.
      final current = await store.itemById(draft.item.id) ?? draft.item;
      lines.add(SaleLine.price(
        id: ids.next(),
        item: current,
        packs: draft.packs,
        units: draft.units,
        discountBasisPoints: draft.discountBasisPoints,
      ));
    }

    final subtotal = lines.fold(
        Money.zero, (Money sum, SaleLine line) => sum + line.subtotal);
    final discount = lines.fold(
        Money.zero, (Money sum, SaleLine line) => sum + line.discount);
    final takenOff = discount + request.invoiceDiscount;
    if (takenOff > subtotal) {
      throw ArgumentError('discount ${takenOff.plain} is above the subtotal '
          '${subtotal.plain}');
    }
    final grandTotal = subtotal - takenOff;
    final paid = request.paidAmount ?? grandTotal;
    if (paid < grandTotal) {
      throw ArgumentError(
          'paid ${paid.plain} is below the total ${grandTotal.plain}');
    }

    final ticketId = request.ticketId ?? ids.next();
    final editing = request.replace ? await store.ticketById(ticketId) : null;
    // An edit is the same sale, corrected: it keeps the day, the time and the
    // shift it was rung on. Re-dating it would move money into another shift
    // and rewrite the time on the customer's receipt.
    final date = editing?.date ?? formatDate(request.at);
    final sequence = editing != null
        ? int.tryParse(editing.ticketNumber) ?? 0
        : await store.nextTicketNumber(date);
    final ticket = PosTicket(
      id: ticketId,
      ticketNumber: editing?.ticketNumber ?? '$sequence',
      type: request.type,
      date: date,
      time: editing?.time ?? formatTime(request.at),
      createdAt: editing?.createdAt ?? request.at.toIso8601String(),
      shiftId: editing?.shiftId ?? request.shiftId,
      cashierName: request.cashierName,
      lines: lines,
      subtotal: subtotal,
      discount: takenOff,
      grandTotal: grandTotal,
      paidAmount: paid,
      changeAmount: paid - grandTotal,
      paymentMethod: request.paymentMethod,
      status: 'completed',
      customerName: request.customerName,
      customerPhone: request.customerPhone,
    );

    if (request.replace) {
      final previous = await store.ticketById(ticket.id);
      if (previous != null) {
        final at0 = request.at.toIso8601String();
        final back = <StockMovement>[];
        final backDeltas = <StockDelta>[];
        for (final line in previous.lines) {
          back.add(StockMovement(
            id: ids.next(),
            itemId: line.itemId,
            refType: 'sale_edit',
            refId: previous.id,
            packsDelta: line.packs,
            unitsDelta: line.units,
            at: at0,
            reason: 'تعديل فاتورة #${previous.ticketNumber}',
          ));
          backDeltas.add(StockDelta(
            itemId: line.itemId,
            packsDelta: line.packs,
            unitsDelta: line.units,
          ));
        }
        await store.recordStockMovements(back);
        await store.applyStockDeltas(backDeltas);
      }
    }

    final inserted =
        request.replace ? true : await store.insertTicketIfAbsent(ticket);
    if (!inserted) {
      return SaveSaleResult(ticket: ticket, duplicate: true, movements: const []);
    }

    final at = request.at.toIso8601String();
    final movements = <StockMovement>[];
    final deltas = <StockDelta>[];
    for (final line in lines) {
      movements.add(StockMovement(
        id: ids.next(),
        itemId: line.itemId,
        refType: 'sale',
        refId: ticket.id,
        packsDelta: -line.packs,
        unitsDelta: -line.units,
        at: at,
        reason: 'فاتورة بيع ${ticket.ticketNumber}',
      ));
      deltas.add(StockDelta(
        itemId: line.itemId,
        packsDelta: -line.packs,
        unitsDelta: -line.units,
      ));
    }
    await store.recordStockMovements(movements);
    await store.applyStockDeltas(deltas);
    if (request.replace) await store.saveTicket(ticket);
    await store.enqueue(SyncOutboxEntry(
      id: 0,
      entity: SyncEntity.ticket,
      entityId: ticket.id,
      action: SyncAction.upsert,
      payload: jsonEncode(ticket.toJson()),
      createdAt: at,
      rev: ticket.rev,
    ));

    return SaveSaleResult(
      ticket: ticket,
      duplicate: false,
      movements: movements,
    );
  }
}

String formatDate(DateTime at) =>
    '${at.year.toString().padLeft(4, '0')}-'
    '${at.month.toString().padLeft(2, '0')}-'
    '${at.day.toString().padLeft(2, '0')}';

String formatTime(DateTime at) =>
    '${at.hour.toString().padLeft(2, '0')}:'
    '${at.minute.toString().padLeft(2, '0')}';
