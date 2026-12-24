import '../models/expense.dart';
import '../models/sale.dart';

/// Which shift a moment belongs to, and where that shift starts and ends.
///
/// His counter runs two: الصباحي من 8 الصبح لـ4 العصر، والمسائي من 4 العصر
/// لـ11 بالليل. The evening does not stop at midnight: it runs until the
/// morning shift opens, because the money in the drawer does not move at
/// midnight, and the morning opens on the cash the evening counted. A sale at
/// half past eleven, or a delivery paid at seven in the morning, is in the
/// evening's book — that is the only place it can be for the morning's opening
/// to match the box.
enum ShiftKind { morning, evening }

class ShiftWindow {
  const ShiftWindow({required this.date, required this.kind});

  /// `yyyy-mm-dd` of the day the shift belongs to. The evening of the 24th
  /// keeps the 24th even after midnight.
  final String date;
  final ShiftKind kind;

  static const int morningStartHour = 8;
  static const int eveningStartHour = 16;
  static const int eveningEndHour = 23;

  /// The shift a moment belongs to.
  factory ShiftWindow.at(DateTime moment) {
    final day = DateTime(moment.year, moment.month, moment.day);
    if (moment.hour >= eveningStartHour) {
      return ShiftWindow(date: _key(day), kind: ShiftKind.evening);
    }
    if (moment.hour >= morningStartHour) {
      return ShiftWindow(date: _key(day), kind: ShiftKind.morning);
    }
    // Before the morning opens: still the evening that has not been closed.
    final yesterday = day.subtract(const Duration(days: 1));
    return ShiftWindow(date: _key(yesterday), kind: ShiftKind.evening);
  }

  /// The shift before this one, and the one after, so the page can step
  /// through them in the order they happened.
  ShiftWindow get previous => kind == ShiftKind.evening
      ? ShiftWindow(date: date, kind: ShiftKind.morning)
      : ShiftWindow(
          date: _key(_parse(date).subtract(const Duration(days: 1))),
          kind: ShiftKind.evening,
        );

  ShiftWindow get next => kind == ShiftKind.morning
      ? ShiftWindow(date: date, kind: ShiftKind.evening)
      : ShiftWindow(
          date: _key(_parse(date).add(const Duration(days: 1))),
          kind: ShiftKind.morning,
        );

  /// When it starts and when it ends. The evening ends when the next morning
  /// opens, not at midnight.
  DateTime get start {
    final day = _parse(date);
    return kind == ShiftKind.morning
        ? DateTime(day.year, day.month, day.day, morningStartHour)
        : DateTime(day.year, day.month, day.day, eveningStartHour);
  }

  DateTime get end {
    final day = _parse(date);
    return kind == ShiftKind.morning
        ? DateTime(day.year, day.month, day.day, eveningStartHour)
        : DateTime(day.year, day.month, day.day + 1, morningStartHour);
  }

  /// `2026-12-24 08:00` … `2026-12-24 16:00`, the shape the database keeps.
  String get startStamp => _stamp(start);
  String get endStamp => _stamp(end);

  bool contains(DateTime moment) => !moment.isBefore(start) && moment.isBefore(end);

  /// The id a closed shift of this window carries, so two shifts of one day
  /// never collide the way a day-keyed id would.
  String get storeId => 'shift-$date-${kind == ShiftKind.morning ? 'm' : 'e'}';

  /// «الشيفت الصباحي · 8 الصبح — 4 العصر»
  String get title => kind == ShiftKind.morning
      ? 'الشيفت الصباحي · 8 الصبح — 4 العصر'
      : 'الشيفت المسائي · 4 العصر — 11 بالليل';

  /// The short name on its own, for a confirmation or a reminder.
  String get name => kind == ShiftKind.morning ? 'الشيفت الصباحي' : 'الشيفت المسائي';

  /// The date written the way he writes it.
  String get dayLabel {
    final day = _parse(date);
    return '${day.day.toString().padLeft(2, '0')}/'
        '${day.month.toString().padLeft(2, '0')}/${day.year}';
  }

  /// The tickets written inside this shift.
  List<PosTicket> ticketsIn(List<PosTicket> tickets) => tickets
      .where((ticket) => contains(_moment(ticket.date, ticket.time)))
      .toList();

  /// The drawer lines written inside this shift.
  List<Expense> linesIn(List<Expense> lines) => lines
      .where((line) => contains(_moment(line.date, line.time)))
      .toList();

  static DateTime _moment(String? date, String? time) {
    final day = _parse(date ?? '');
    final parts = (time ?? '').split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return DateTime(day.year, day.month, day.day, hour, minute);
  }

  static DateTime _parse(String date) {
    final parts = date.split('-');
    if (parts.length != 3) return DateTime(2000, 1, 1);
    return DateTime(
      int.tryParse(parts[0]) ?? 2000,
      int.tryParse(parts[1]) ?? 1,
      int.tryParse(parts[2]) ?? 1,
    );
  }

  static String _key(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  static String _stamp(DateTime at) =>
      '${_key(at)} ${at.hour.toString().padLeft(2, '0')}:'
      '${at.minute.toString().padLeft(2, '0')}';
}
