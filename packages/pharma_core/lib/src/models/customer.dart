/// A person who buys at the counter. A record, not an account: every sale is
/// cash, so there is no balance here and nothing to settle later.
class Customer {
  const Customer({
    required this.id,
    required this.name,
    this.phone = '',
    this.note,
    this.createdAt = '',
    this.rev = 1,
  });

  final int id;
  final String name;
  final String phone;
  final String? note;
  final String createdAt;
  final int rev;

  /// Two records are the same person when the phone matches, and by name when
  /// there is no phone to compare.
  String get key => phone.trim().isNotEmpty ? phone.trim() : name.trim();

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        if (note != null) 'note': note,
        'createdAt': createdAt,
        'rev': rev,
      };

  Customer copyWith({
    String? name,
    String? phone,
    String? note,
    int? rev,
  }) =>
      Customer(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        note: note ?? this.note,
        createdAt: createdAt,
        rev: rev ?? this.rev,
      );
}
