import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

/// The two shifts his counter runs, and the two cases his rule does not name:
/// money after 11 at night, and money before 8 in the morning.
void main() {
  test('a moment belongs to the shift that was open at that hour', () {
    expect(ShiftWindow.at(DateTime(2026, 12, 24, 8, 0)).kind, ShiftKind.morning);
    expect(ShiftWindow.at(DateTime(2026, 12, 24, 15, 59)).kind,
        ShiftKind.morning);
    expect(ShiftWindow.at(DateTime(2026, 12, 24, 16, 0)).kind,
        ShiftKind.evening);
    expect(ShiftWindow.at(DateTime(2026, 12, 24, 23, 0)).kind,
        ShiftKind.evening);
    // Half past eleven at night: still the evening of the 24th, not a new day.
    final late = ShiftWindow.at(DateTime(2026, 12, 24, 23, 30));
    expect(late.kind, ShiftKind.evening);
    expect(late.date, '2026-12-24');
    // Seven in the morning on the 25th: the evening of the 24th has not been
    // closed, so that is where the money went.
    final early = ShiftWindow.at(DateTime(2026, 12, 25, 7, 0));
    expect(early.kind, ShiftKind.evening);
    expect(early.date, '2026-12-24');
  });

  test('the evening ends when the next morning opens, not at midnight', () {
    const evening = ShiftWindow(date: '2026-12-24', kind: ShiftKind.evening);
    expect(evening.start, DateTime(2026, 12, 24, 16));
    expect(evening.end, DateTime(2026, 12, 25, 8));
    expect(evening.startStamp, '2026-12-24 16:00');
    expect(evening.endStamp, '2026-12-25 08:00');
    expect(evening.contains(DateTime(2026, 12, 25, 7, 30)), isTrue);
    expect(evening.contains(DateTime(2026, 12, 25, 8, 0)), isFalse);

    const morning = ShiftWindow(date: '2026-12-24', kind: ShiftKind.morning);
    expect(morning.startStamp, '2026-12-24 08:00');
    expect(morning.endStamp, '2026-12-24 16:00');
  });

  test('stepping through shifts crosses midnight in the right order', () {
    const evening = ShiftWindow(date: '2026-12-24', kind: ShiftKind.evening);
    expect(evening.next.date, '2026-12-25');
    expect(evening.next.kind, ShiftKind.morning);
    expect(evening.previous.date, '2026-12-24');
    expect(evening.previous.kind, ShiftKind.morning);

    const morning = ShiftWindow(date: '2026-12-25', kind: ShiftKind.morning);
    expect(morning.previous.date, '2026-12-24');
    expect(morning.previous.kind, ShiftKind.evening);
  });

  test('the tickets and the lines of a shift are only its own', () {
    PosTicket ticket(String id, String date, String time) => PosTicket(
          id: id,
          ticketNumber: id,
          type: 'sale',
          date: date,
          time: time,
          createdAt: '$date $time',
          shiftId: 1,
          cashierName: 'محمد',
          lines: const [],
          subtotal: Money.zero,
          discount: Money.zero,
          grandTotal: Money.zero,
          paidAmount: Money.zero,
          changeAmount: Money.zero,
          paymentMethod: 'cash',
          status: 'completed',
        );
    final tickets = [
      ticket('morning', '2026-12-24', '10:00'),
      ticket('evening', '2026-12-24', '18:00'),
      ticket('late', '2026-12-24', '23:40'),
      ticket('dawn', '2026-12-25', '06:30'),
      ticket('next', '2026-12-25', '09:00'),
    ];
    const morning = ShiftWindow(date: '2026-12-24', kind: ShiftKind.morning);
    const evening = ShiftWindow(date: '2026-12-24', kind: ShiftKind.evening);
    expect(morning.ticketsIn(tickets).map((t) => t.id), ['morning']);
    expect(evening.ticketsIn(tickets).map((t) => t.id),
        ['evening', 'late', 'dawn']);

    final lines = [
      Expense(id: 'a', date: '2026-12-24', time: '12:00', amount: Money(100)),
      Expense(id: 'b', date: '2026-12-24', time: '21:00', amount: Money(200)),
      Expense(id: 'c', date: '2026-12-25', time: '07:15', amount: Money(300)),
    ];
    expect(morning.linesIn(lines).map((e) => e.id), ['a']);
    expect(evening.linesIn(lines).map((e) => e.id), ['b', 'c']);
  });

  test('the opening is the count before it, or the expected figure, or his', () {
    final counted = ShiftOpening.of(
        previousCounted: Money.parse('2822.00'),
        previousExpected: Money.parse('2800.00'));
    expect(counted.amount, Money.parse('2822.00'));
    expect(counted.source, OpeningSource.counted);
    expect(counted.note, isEmpty);

    final unclosed = ShiftOpening.of(
        previousCounted: null, previousExpected: Money.parse('2822.00'));
    expect(unclosed.amount, Money.parse('2822.00'));
    expect(unclosed.source, OpeningSource.unclosedExpected);
    expect(unclosed.note,
        'افتتاحي من شيفت مش مقفول · المتوقع 2,822.00 · مش معدود');

    final first = ShiftOpening.of(previousCounted: null, previousExpected: null);
    expect(first.amount, Money.zero);
    expect(first.isTyped, isTrue);
  });

  test('the title says which shift and its hours', () {
    const morning = ShiftWindow(date: '2026-12-24', kind: ShiftKind.morning);
    const evening = ShiftWindow(date: '2026-12-24', kind: ShiftKind.evening);
    expect(morning.title, 'الشيفت الصباحي · 8 الصبح — 4 العصر');
    expect(evening.title, 'الشيفت المسائي · 4 العصر — 11 بالليل');
    expect(evening.dayLabel, '24/12/2026');
  });
}
