import '../ids.dart';
import '../models/purchase.dart';
import '../models/sale.dart';
import '../models/stock.dart';
import '../money.dart';
import '../store/pharmacy_store.dart';
import 'save_sale.dart' show formatDate, formatTime;

/// A line that could not come back in full because the shop no longer has it.
class VoidShortfall {
  const VoidShortfall({
    required this.name,
    required this.packs,
    required this.units,
    required this.leftInShop,
  });

  final String name;
  final int packs;
  final int units;
  final int leftInShop;
}

class VoidResult {
  const VoidResult({required this.shortfalls});

  /// Empty for a voided sale, because the goods are coming back, not going
  /// out. A voided supplier invoice can come up short: what was sold cannot
  /// leave the shop twice.
  final List<VoidShortfall> shortfalls;

  bool get isShort => shortfalls.isNotEmpty;
}

/// Undoes a saved sale ticket: the goods go back on the shelf and the ticket
/// is marked ملغاة. Nothing is deleted — the archive keeps the row so the day
/// still adds up, and the ticket keeps its number.
class VoidSale {
  VoidSale({
    required this.store,
    IdGenerator? ids,
    DateTime Function()? clock,
  })  : ids = ids ?? UlidGenerator(),
        clock = clock ?? DateTime.now;

  final PharmacyStore store;
  final IdGenerator ids;
  final DateTime Function() clock;

  Future<PosTicket> call(String ticketId) async {
    final ticket = await store.ticketById(ticketId);
    if (ticket == null) throw StateError('unknown ticket $ticketId');
    if (ticket.status == 'voided') return ticket;

    final at = clock().toIso8601String();
    final movements = <StockMovement>[];
    final deltas = <StockDelta>[];
    for (final line in ticket.lines) {
      movements.add(StockMovement(
        id: ids.next(),
        itemId: line.itemId,
        refType: 'sale_void',
        refId: ticket.id,
        packsDelta: line.packs,
        unitsDelta: line.units,
        at: at,
        reason: 'إلغاء فاتورة #${ticket.ticketNumber}',
      ));
      deltas.add(StockDelta(
        itemId: line.itemId,
        packsDelta: line.packs,
        unitsDelta: line.units,
      ));
    }
    await store.recordStockMovements(movements);
    await store.applyStockDeltas(deltas);

    final voided = ticket.copyWith(status: 'voided', rev: ticket.rev + 1);
    await store.saveTicket(voided);
    return voided;
  }
}

/// Undoes a saved supplier invoice: the boxes come back out of the shop and
/// the invoice is marked ملغاة.
///
/// What was already sold cannot leave twice, so each line gives back only
/// what is still on the shelf; the rest is reported, not invented.
class VoidPurchase {
  VoidPurchase({
    required this.store,
    IdGenerator? ids,
    DateTime Function()? clock,
  })  : ids = ids ?? UlidGenerator(),
        clock = clock ?? DateTime.now;

  final PharmacyStore store;
  final IdGenerator ids;
  final DateTime Function() clock;

  Future<({PurchaseInvoice invoice, VoidResult result})> call(
      String invoiceId) async {
    final invoice = await store.purchaseById(invoiceId);
    if (invoice == null) throw StateError('unknown invoice $invoiceId');
    if (invoice.status == 'voided') {
      return (invoice: invoice, result: const VoidResult(shortfalls: []));
    }

    final at = clock().toIso8601String();
    final movements = <StockMovement>[];
    final deltas = <StockDelta>[];
    final shortfalls = <VoidShortfall>[];
    for (final line in invoice.lines) {
      final item = await store.itemById(line.itemId);
      final wantedStrips = line.packsReceived * (item?.parts ?? 1) + line.units;
      final onHand = item?.stripsOnHand ?? 0;
      final takeStrips = wantedStrips <= onHand ? wantedStrips : onHand;
      final takePacks =
          item == null ? line.packsReceived : takeStrips ~/ item.parts;
      final takeUnits = item == null ? line.units : takeStrips % item.parts;
      if (takeStrips < wantedStrips && item != null) {
        final left = wantedStrips - takeStrips;
        shortfalls.add(VoidShortfall(
          name: item.name,
          packs: left ~/ item.parts,
          units: left % item.parts,
          leftInShop: onHand ~/ item.parts,
        ));
      }
      if (takeStrips == 0) continue;
      movements.add(StockMovement(
        id: ids.next(),
        itemId: line.itemId,
        refType: 'purchase_void',
        refId: invoice.id,
        packsDelta: -takePacks,
        unitsDelta: -takeUnits,
        at: at,
        reason: 'إلغاء فاتورة مورد ${invoice.invoiceCode}',
      ));
      deltas.add(StockDelta(
        itemId: line.itemId,
        packsDelta: -takePacks,
        unitsDelta: -takeUnits,
      ));
    }
    await store.recordStockMovements(movements);
    await store.applyStockDeltas(deltas);

    final voided = invoice.copyWith(status: 'voided', rev: invoice.rev + 1);
    await store.savePurchase(voided);
    return (invoice: voided, result: VoidResult(shortfalls: shortfalls));
  }
}

/// Takes goods back from a customer: a return ticket that carries the same
/// lines, the money going out, and the stock coming back in. The ticket it
/// came from is marked مرتجعة so the same sale cannot be returned twice.
class ReturnSale {
  ReturnSale({
    required this.store,
    IdGenerator? ids,
    DateTime Function()? clock,
  })  : ids = ids ?? UlidGenerator(),
        clock = clock ?? DateTime.now;

  final PharmacyStore store;
  final IdGenerator ids;
  final DateTime Function() clock;

  /// [lineIndexes] is which lines came back; every line when null. The money
  /// returned is what those lines were actually sold for, discounts included.
  Future<PosTicket> call(String ticketId, {List<int>? lineIndexes}) async {
    final ticket = await store.ticketById(ticketId);
    if (ticket == null) throw StateError('unknown ticket $ticketId');
    if (ticket.status == 'returned') {
      throw StateError('ticket ${ticket.ticketNumber} is already returned');
    }

    final picked = lineIndexes == null
        ? ticket.lines
        : [
            for (var i = 0; i < ticket.lines.length; i++)
              if (lineIndexes.contains(i)) ticket.lines[i]
          ];
    if (picked.isEmpty) throw ArgumentError('a return needs a line');

    // A ticket that already gave something back cannot give the same line back
    // again. Without this, two taps on the same line handed the money back
    // twice and put the boxes on the shelf twice, and nothing on any screen
    // said so. A return written since the column exists names the ticket it
    // came from; the older ones are found by the movement that carried them.
    final already = await store.returnsForTicket(ticketId);
    if (already.isNotEmpty) {
      throw StateError(
          'الفاتورة ${ticket.ticketNumber} رجع منها صنف قبل كده — '
          'مينفعش يترجع تاني');
    }
    for (final itemId in picked.map((line) => line.itemId).toSet()) {
      final movements = await store.movementsForItem(itemId);
      final alreadyReturned = movements.any((movement) {
        if (!movement.refType.startsWith('sale_return')) return false;
        if (movement.refType == 'sale_return:$ticketId') return true;
        final number = ticket.ticketNumber;
        return number != null && movement.reason.contains('#$number');
      });
      if (alreadyReturned) {
        throw StateError(
            'الفاتورة ${ticket.ticketNumber} رجع منها صنف قبل كده — '
            'مينفعش يترجع تاني');
      }
    }

    final now = clock();
    final total =
        picked.fold(Money.zero, (Money sum, SaleLine line) => sum + line.lineTotal);
    final returned = PosTicket(
      id: ids.next(),
      ticketNumber: '${await store.nextTicketNumber(formatDate(now))}',
      type: 'return',
      date: formatDate(now),
      time: formatTime(now),
      createdAt: now.toIso8601String(),
      shiftId: ticket.shiftId,
      cashierName: ticket.cashierName,
      lines: picked,
      subtotal: picked.fold(
          Money.zero, (Money sum, SaleLine line) => sum + line.subtotal),
      discount: picked.fold(
          Money.zero, (Money sum, SaleLine line) => sum + line.discount),
      grandTotal: -total,
      paidAmount: -total,
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
      customerName: ticket.customerName,
      customerPhone: ticket.customerPhone,
      originalTicketId: ticketId,
    );

    final at = now.toIso8601String();
    final movements = <StockMovement>[];
    final deltas = <StockDelta>[];
    for (final line in picked) {
      movements.add(StockMovement(
        id: ids.next(),
        itemId: line.itemId,
        refType: 'sale_return:$ticketId',
        refId: returned.id,
        packsDelta: line.packs,
        unitsDelta: line.units,
        at: at,
        reason: 'مرتجع فاتورة #${ticket.ticketNumber}',
      ));
      deltas.add(StockDelta(
        itemId: line.itemId,
        packsDelta: line.packs,
        unitsDelta: line.units,
      ));
    }
    await store.recordStockMovements(movements);
    await store.applyStockDeltas(deltas);
    await store.saveTicket(returned);
    // A ticket is marked مرتجعة only when every line came back. A partial
    // return leaves it as it was, so the rest can still come back later and
    // the money never counts twice.
    if (picked.length == ticket.lines.length) {
      await store.saveTicket(
          ticket.copyWith(status: 'returned', rev: ticket.rev + 1));
    }
    return returned;
  }
}

/// Saves a customer onto a ticket he already saved, so a sale made to a name
/// is still that name's when he looks it up later.
class NameTicketCustomer {
  const NameTicketCustomer({required this.store});

  final PharmacyStore store;

  Future<PosTicket> call(String ticketId,
      {required String name, String? phone}) async {
    final ticket = await store.ticketById(ticketId);
    if (ticket == null) throw StateError('unknown ticket $ticketId');
    final named = ticket.copyWith(
      customerName: name.trim().isEmpty ? null : name.trim(),
      customerPhone: (phone ?? '').trim().isEmpty ? null : phone!.trim(),
      rev: ticket.rev + 1,
    );
    await store.saveTicket(named);
    return named;
  }
}
