import 'package:pharma_core/pharma_core.dart';

import 'invoice_filter.dart' show parseDay;
import 'shift_number.dart';

import '../widgets/common.dart' show daysToExpiry, todayKey;
import 'shortages.dart';

/// The numbers the المزيد list and the screens under it ask for, all read from
/// the store in one pass so every screen shows the same figure for the same
/// thing.
/// The day a ticket was sold.
///
/// A ticket carries its date twice: `date` is the printed form the paper uses
/// (22/11/2026) and `createdAt` is ISO. `DateTime.tryParse` returns null on the
/// printed one, and three numbers in this file were quietly computed from that
/// null — every sale in the last ninety days counted as no sale at all.
DateTime? saleDay(PosTicket ticket) =>
    // The printed day first: it is the day of the sale. `createdAt` is when
    // the row was written, which for the history he brought in is the day of
    // the import, not the day he sold it.
    parseDay(ticket.date) ??
    DateTime.tryParse(ticket.createdAt) ??
    DateTime.tryParse(ticket.date);

class ShopStats {
  const ShopStats({
    required this.items,
    required this.tickets,
    required this.vendorCount,
    required this.shortages,
    required this.expiring,
    required this.dead,
    required this.customers,
    required this.savedCustomers,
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
  final List<Customer> savedCustomers;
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
    final saved = await store.customers();
    final from = at.subtract(const Duration(days: 120));
    final tickets = liveTickets(
        await store.ticketsBetween(todayKey(from), todayKey(at)));
    final todayTickets =
        liveTickets(await store.ticketsForDate(todayKey(at)));
    final todayExpenses =
        await store.expensesBetween(todayKey(at), todayKey(at));
    final expenses = DrawerTotals.of(todayExpenses).outCash;
    final totals = DayTotals.of(todayKey(at), todayTickets);

    // نواقص is movement, not the catalog: an item counts only after an
    // operation has touched it, and only while its own limit is above its
    // stock. An item he never touched is not a shortage, even at zero.
    final moved = await store.movedItemIds();
    final short = items.where((item) => isShortage(item, moved)).length;
    final expiring = items
        .where((item) =>
            item.stockPacks > 0 &&
            daysToExpiry(item.expiryDate, at) <= 90 &&
            daysToExpiry(item.expiryDate, at) >= 0)
        .length;

    final lastSale = <int, DateTime>{};
    for (final ticket in tickets) {
      if (ticket.status != 'completed') continue;
      final when = saleDay(ticket);
      if (when == null) continue;
      for (final line in ticket.lines) {
        final seen = lastSale[line.itemId];
        if (seen == null || when.isAfter(seen)) lastSale[line.itemId] = when;
      }
    }
    final dead = items.where((item) {
      if (item.stockPacks <= 0) return false;
      final seen = lastSale[item.id];
      // Ninety days means still selling: an item sold exactly ninety days ago
      // is not evidence that it stopped moving, and marking it dead would have
      // him stop stocking something that sells.
      return seen == null || at.difference(seen).inDays > 90;
    }).length;

    final people = mergeCustomers(tickets, saved);

    // The shift number the shop is on, from the one place that decides it.
    final shift = await shiftNumberFor(store);

    return ShopStats(
      items: items,
      tickets: tickets,
      vendorCount: vendors.length,
      shortages: short,
      expiring: expiring,
      dead: dead,
      customers: people.length,
      savedCustomers: saved,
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
      final when = saleDay(ticket);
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

  /// The people who buy here: every customer with a ticket in the window,
  /// merged with the ones saved by hand so a name is picked, not retyped. A
  /// saved record wins on the name and phone it carries; a person only known
  /// from tickets still shows, with their id left null until they are saved.
  List<CustomerRowView> customerRows() => mergeCustomers(tickets, savedCustomers);

  /// Same merge, without building a ShopStats first, so the count in the
  /// header and the rows under it can never disagree.
  static List<CustomerRowView> mergeCustomers(
      List<PosTicket> tickets, List<Customer> saved) {
    String keyOf(String phone, String name) {
      final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
      return digits.isNotEmpty ? 'p:$digits' : 'n:${name.trim()}';
    }

    final byKey = <String, CustomerRowView>{};
    for (final ticket in tickets) {
      if (ticket.status != 'completed') continue;
      final phone = ticket.customerPhone?.trim() ?? '';
      final name = ticket.customerName?.trim() ?? '';
      if (phone.isEmpty && name.isEmpty) continue;
      final key = keyOf(phone, name);
      final when = saleDay(ticket);
      final row = byKey[key];
      if (row == null) {
        byKey[key] = CustomerRowView(
          name: name.isEmpty ? phone : name,
          phone: phone,
          total: ticket.grandTotal,
          last: when,
          visits: 1,
        );
      } else {
        final newer = row.last == null || (when != null && when.isAfter(row.last!));
        byKey[key] = CustomerRowView(
          id: row.id,
          name: row.name,
          phone: row.phone,
          note: row.note,
          total: row.total + ticket.grandTotal,
          last: newer ? when : row.last,
          visits: row.visits + 1,
        );
      }
    }
    for (final customer in saved) {
      final key = keyOf(customer.phone, customer.name);
      final row = byKey[key];
      byKey[key] = CustomerRowView(
        id: customer.id,
        name: customer.name,
        phone: customer.phone.isEmpty ? (row?.phone ?? '') : customer.phone,
        note: customer.note,
        total: row?.total ?? Money.zero,
        last: row?.last,
        visits: row?.visits ?? 0,
      );
    }
    final rows = byKey.values.toList()
      ..sort((a, b) {
        final byTotal = b.total.piasters.compareTo(a.total.piasters);
        if (byTotal != 0) return byTotal;
        return a.name.compareTo(b.name);
      });
    return rows;
  }
}

/// One person in العملاء: the saved record when there is one, carrying what
/// the counter sold them. No balance: the counter is cash only.
class CustomerRowView {
  const CustomerRowView({
    this.id,
    required this.name,
    this.phone = '',
    this.note,
    required this.total,
    this.last,
    this.visits = 0,
  });

  /// The saved customer's id, or null when the person is only known from
  /// tickets and has not been saved yet.
  final int? id;
  final String name;
  final String phone;
  final String? note;
  final Money total;
  final DateTime? last;
  final int visits;

  bool get saved => id != null;
}

/// The tickets that count: a voided one keeps its row in the archive but its
/// money never reaches a total. A return is a ticket too, with the money
/// negative, so the day nets out by itself.
List<PosTicket> liveTickets(List<PosTicket> tickets) =>
    tickets.where((ticket) => ticket.status != 'voided').toList();
