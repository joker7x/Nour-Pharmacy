/// One line in the shortages notebook: an item he wrote down by hand, or one
/// the till wrote down for him when a box ran out during the day. Every day is
/// its own page, so yesterday's page stays as he left it.
class ShortageNote {
  const ShortageNote({
    required this.id,
    required this.date,
    required this.time,
    required this.name,
    this.itemId,
    this.source = 'manual',
    this.rev = 1,
  });

  final String id;

  /// `yyyy-mm-dd`, the page the note belongs to.
  final String date;
  final String time;
  final String name;
  final int? itemId;

  /// `manual` when he typed it, `sale` when the till ran the item out.
  final String source;
  final int rev;

  bool get fromSale => source == 'sale';

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'time': time,
        'name': name,
        'itemId': itemId,
        'source': source,
        'rev': rev,
      };
}
