import '../models/sale.dart';
import '../money.dart';
import '../store/pharmacy_store.dart';

/// Everything the counter needs at closing time, computed from the tickets of
/// one day. No stored totals: the tickets are the truth, so the report can
/// never drift from them.
class DayTotals {
  const DayTotals({
    required this.date,
    required this.ticketCount,
    required this.gross,
    required this.returns,
    required this.discount,
    required this.net,
    required this.cost,
    required this.cash,
    required this.card,
    required this.credit,
    required this.packsSold,
    required this.stripsSold,
  });

  factory DayTotals.of(String date, List<PosTicket> tickets) {
    var gross = Money.zero;
    var returns = Money.zero;
    var discount = Money.zero;
    var cost = Money.zero;
    var cash = Money.zero;
    var card = Money.zero;
    var credit = Money.zero;
    var packs = 0;
    var strips = 0;
    var count = 0;

    for (final ticket in tickets) {
      // A return is money going back out, whatever shape the row takes: the
      // return ticket itself (negative total), or the sale it came from when
      // the whole sale came back. The goods' cost comes back out with it, so
      // the profit is not counted on what the shop no longer sold.
      if (ticket.type == 'return') {
        returns = returns + Money(ticket.grandTotal.piasters.abs());
        cost = cost - Money(ticket.cost.piasters.abs());
        continue;
      }
      // A returned sale still happened: it counts as a sale here, and the
      // return ticket above takes the same money back out, so the day nets to
      // zero by itself. A voided ticket is the one that is out of the money.
      if (ticket.status != 'completed' && ticket.status != 'returned') {
        continue;
      }
      count++;
      gross = gross + ticket.grandTotal;
      discount = discount + ticket.discount;
      cost = cost + ticket.cost;
      switch (ticket.paymentMethod) {
        case 'card':
          card = card + ticket.grandTotal;
        case 'credit':
          credit = credit + ticket.grandTotal;
        default:
          cash = cash + ticket.grandTotal;
      }
      packs += ticket.packsSold;
      strips += ticket.stripsSold;
    }

    return DayTotals(
      date: date,
      ticketCount: count,
      gross: gross,
      returns: returns,
      discount: discount,
      net: gross - returns,
      cost: cost,
      cash: cash,
      card: card,
      credit: credit,
      packsSold: packs,
      stripsSold: strips,
    );
  }

  final String date;
  final int ticketCount;
  final Money gross;
  final Money returns;
  final Money discount;
  final Money net;
  final Money cost;
  final Money cash;
  final Money card;
  final Money credit;
  final int packsSold;
  final int stripsSold;

  /// Cash the drawer should hold for the day, before any payout.
  Money get drawerCash => cash;

  Money get profit => net - cost;

  Money get average =>
      ticketCount == 0 ? Money.zero : Money(net.piasters ~/ ticketCount);

  /// The shift report, as it would be printed.
  Map<String, dynamic> toJson() => {
        'date': date,
        'tickets': ticketCount,
        'gross': gross.toPostgres(),
        'returns': returns.toPostgres(),
        'discount': discount.toPostgres(),
        'net': net.toPostgres(),
        'cost': cost.toPostgres(),
        'profit': profit.toPostgres(),
        'cash': cash.toPostgres(),
        'card': card.toPostgres(),
        'credit': credit.toPostgres(),
        'packs': packsSold,
        'strips': stripsSold,
        'average': average.toPostgres(),
      };
}

/// Reads the day back from the store and totals it.
class DayClose {
  const DayClose(this.store);

  final PharmacyStore store;

  Future<DayTotals> call(String date) async {
    final tickets = await store.ticketsForDate(date);
    return DayTotals.of(date, tickets);
  }
}
