import '../money.dart';

/// Cash paid out of the drawer: electricity, cleaning, a courier, tea. The
/// shift report subtracts these from the net cash, which is why the drawer can
/// never be guessed from the tickets alone.
class Expense {
  const Expense({
    required this.id,
    required this.date,
    required this.time,
    required this.amount,
    this.kind = 'general',
    this.note,
    this.rev = 1,
  });

  final String id;
  final String date;
  final String time;
  final Money amount;
  final String kind;
  final String? note;
  final int rev;

  String get label => switch (kind) {
        'bills' => 'فواتير',
        'transport' => 'مواصلات',
        'cleaning' => 'نظافة',
        'maintenance' => 'صيانة',
        'salary' => 'يومية',
        _ => 'مصاريف',
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'time': time,
        'kind': kind,
        'amount': amount.asJson,
        if (note != null) 'note': note,
        'rev': rev,
      };
}
