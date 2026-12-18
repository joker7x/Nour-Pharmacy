import 'package:pharma_core/pharma_core.dart';

import '../widgets/common.dart' show daysToExpiry, todayKey;

/// The numbers the المزيد list and the screens under it ask for, all read from
/// the store in one pass so every screen shows the same figure for the same
/// thing.
class ShopStats {
  const ShopStats({
    required this.items,
    required this.tickets,
    required this.vendorCount,
    required this.shortages,
    required this.expiring,
    required this.dead,
    required this.customers,
    required this.drawer,
    required this.profit,
    required this.sales,
    required this.ticketCount,
    required this.shiftNumber,
    required this.today,
    required this.expenses,
  });

  final List<Item> items;
  final List<PosTicket> tickets;
  final int vendorCount;
  final int shortages;
  final int expiring;
  final int dead;
  final int customers;
  final Money drawer;
  final Money profit;
  final Money sales;
  final int ticketCount;
  final int shiftNumber;
  final List<PosTicket> today;

  /// Cash taken out of the drawer today.
  final Money expenses;

  static Future<ShopStats> load(PharmacyStore store, {DateTime? now}) async {
    final at = now ?? DateTime.now();
    final items = await store.allItems();
    final vendors = await store.vendors();
    final from = at.subtract(const Duration(days: 120));
    final tickets = await store.ticketsBetween(todayKey(from), todayKey(at));
    final todayTickets = await store.ticketsForDate(todayKey(at));
    final todayExpenses =
        await store.expensesBetween(todayKey(at), todayKey(at));
    final expenses = todayExpenses.fold(
        Money.zero, (Money sum, Expense expense) => sum + expense.amount);
    final totals = DayTotals.of(todayKey(at), todayTickets);

    final short = items.where((item) => item.isBelowMin).length;
    final expiring = items
        .where((item) =>
            item.stockPacks > 0 &&
            daysToExpiry(item.expiryDate, at) <= 90 &&
            daysToExpiry(item.expiryDate, at) >= 0)
        .length;

    final lastSale = <int, DateTime>{};
    for (final ticket in tickets) {
      if (ticket.status != 'completed') continue;
      final when = DateTime.tryParse(ticket.date);
      if (when == null) continue;
      for (final line in ticket.lines) {
        final seen = lastSale[line.itemId];
        if (seen == null || when.isAfter(seen)) lastSale[line.itemId] = when;
      }
    }
    final dead = items.where((item) {
      if (item.stockPacks <= 0) return false;
      final seen = lastSale[item.id];
      return seen == null || at.difference(seen).inDays >= 90;
    }).length;

    final people = <String>{};
    for (final ticket in tickets) {
      final phone = ticket.customerPhone?.trim() ?? '';
      final name = ticket.customerName?.trim() ?? '';
      if (phone.isNotEmpty) people.add(phone);
      if (phone.isEmpty && name.isNotEmpty) people.add(name);
    }

    final shift = todayTickets.fold(1, (int max, PosTicket t) {
      return t.shiftId > max ? t.shiftId : max;
    });

    return ShopStats(
      items: items,
      tickets: tickets,
      vendorCount: vendors.length,
      shortages: short,
      expiring: expiring,
      dead: dead,
      customers: people.length,
      drawer: totals.net - expenses,
      profit: totals.profit,
      sales: totals.net,
      ticketCount: totals.ticketCount,
      shiftNumber: shift,
      today: todayTickets,
      expenses: expenses,
    );
  }

  /// The item list with the last time each one was sold, newest first, for the
  /// واقفة screen.
  List<({Item item, DateTime? lastSale, int days})> deadItems(DateTime now) {
    final lastSale = <int, DateTime>{};
    for (final ticket in tickets) {
      if (ticket.status != 'completed') continue;
      final when = DateTime.tryParse(ticket.date);
      if (when == null) continue;
      for (final line in ticket.lines) {
        final seen = lastSale[line.itemId];
        if (seen == null || when.isAfter(seen)) lastSale[line.itemId] = when;
      }
    }
    final rows = <({Item item, DateTime? lastSale, int days})>[];
    for (final item in items) {
      if (item.stockPacks <= 0) continue;
      final seen = lastSale[item.id];
      final days = seen == null ? 999 : now.difference(seen).inDays;
      if (days >= 90) rows.add((item: item, lastSale: seen, days: days));
    }
    rows.sort((a, b) => b.days.compareTo(a.days));
    return rows;
  }

  /// Every customer the counter has a ticket for, with what they spent.
  List<({String name, String phone, Money total, DateTime? last, int visits})>
      customerRows() {
    final byKey = <String, ({String name, String phone, Money total, DateTime? last, int visits})>{};
    for (final ticket in tickets) {
      if (ticket.status != 'completed') continue;
      final phone = ticket.customerPhone?.trim() ?? '';
      final name = ticket.customerName?.trim() ?? '';
      if (phone.isEmpty && name.isEmpty) continue;
      final key = phone.isNotEmpty ? phone : name;
      final when = DateTime.tryParse(ticket.date);
      final row = byKey[key];
      if (row == null) {
        byKey[key] = (
          name: name.isEmpty ? phone : name,
          phone: phone,
          total: ticket.grandTotal,
          last: when,
          visits: 1,
        );
      } else {
        byKey[key] = (
          name: row.name,
          phone: row.phone,
          total: row.total + ticket.grandTotal,
          last: (row.last == null || (when != null && when.isAfter(row.last!)))
              ? when
              : row.last,
          visits: row.visits + 1,
        );
      }
    }
    final rows = byKey.values.toList()
      ..sort((a, b) => b.total.piasters.compareTo(a.total.piasters));
    return rows;
  }
}
