import '../models/sale.dart' show moneyFromJson;
import '../money.dart';

/// Where one line of a supplier invoice stands.
enum LineState {
  /// One item, and the reading is sure of it.
  matched,

  /// A short list worth showing, none of them certain: he picks.
  candidates,

  /// Nothing close enough to offer: he picks from the whole catalogue.
  unsure;

  static LineState fromName(Object? name) => switch (name) {
        'matched' => LineState.matched,
        'candidates' => LineState.candidates,
        _ => LineState.unsure,
      };
}

/// One item the matcher thought could be the line, with the reason it thought
/// so: the barcode, the name, or how close the spelling is.
class DraftCandidate {
  const DraftCandidate({
    required this.itemId,
    required this.name,
    this.nameAr = '',
    this.score = 0,
    this.by = '',
    this.cost = Money.zero,
    this.sales = Money.zero,
    this.parts = 0,
  });

  final String itemId;
  final String name;
  final String nameAr;
  final double score;
  final String by;

  /// The catalogue's purchase price and its public price for one box, and the
  /// strips in a box. The line is built on the public price, like every other
  /// purchase line in the app.
  final Money cost;
  final Money sales;
  final int parts;

  factory DraftCandidate.fromJson(Map<String, dynamic> json) => DraftCandidate(
        itemId: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        nameAr: json['nameAr']?.toString() ?? '',
        score: (json['score'] as num?)?.toDouble() ?? 0,
        by: json['by']?.toString() ?? '',
        cost: moneyFromJson(json['cost']),
        sales: moneyFromJson(json['sales']),
        parts: (json['packs'] as num?)?.toInt() ?? 0,
      );
}

/// One line of the invoice he is building: what the page or the voice said,
/// and what it turned into once it was tied to the catalogue.
///
/// The price rule is the app's own, the one the purchase screen already uses:
/// a line is built on سعر الجمهور, the supplier's percent comes off that box
/// price, and the line total is the boxes times what is left.
class DraftLine {
  const DraftLine({
    required this.id,
    required this.said,
    this.barcode = '',
    this.itemId = '',
    this.itemName = '',
    this.itemNameAr = '',
    this.packs = 0,
    this.discountBasisPoints = 0,
    this.expiry = '',
    this.publicPrice = Money.zero,
    this.state = LineState.unsure,
    this.candidates = const [],
    this.accepted = false,
  });

  final String id;

  /// What was read or said, kept so he can see what the line came from.
  final String said;
  final String barcode;

  /// The item he ended up with, empty until the line is resolved.
  final String itemId;
  final String itemName;

  /// The item's Arabic name, when the catalogue has one. The Latin name is
  /// what the box prints; this is what he calls it.
  final String itemNameAr;

  final int packs;

  /// Percent off each box, in hundredths: 1500 is 15.00%.
  final int discountBasisPoints;

  /// The label's month and year, `06-28`, or empty when the line has none.
  final String expiry;

  /// سعر الجمهور for one box, before the supplier's percent.
  final Money publicPrice;

  final LineState state;
  final List<DraftCandidate> candidates;

  /// He pressed «اكتب السطر» on this line. A line the assistant just wrote is
  /// not in the invoice yet: it is being written, and the total leaves it out
  /// until he says it is right.
  final bool accepted;

  bool get isResolved => itemId.isNotEmpty;

  /// What one box costs him after the supplier's percent, rounded on the box
  /// itself so the two numbers on the line multiply out to the total.
  Money get boxNet => (publicPrice - publicPrice.percent(discountBasisPoints)).clampZero();

  Money get lineTotal => boxNet.times(packs);

  DraftLine copyWith({
    String? id,
    String? said,
    String? barcode,
    String? itemId,
    String? itemName,
    String? itemNameAr,
    int? packs,
    int? discountBasisPoints,
    String? expiry,
    Money? publicPrice,
    LineState? state,
    List<DraftCandidate>? candidates,
    bool? accepted,
  }) =>
      DraftLine(
        id: id ?? this.id,
        said: said ?? this.said,
        barcode: barcode ?? this.barcode,
        itemId: itemId ?? this.itemId,
        itemName: itemName ?? this.itemName,
        itemNameAr: itemNameAr ?? this.itemNameAr,
        packs: packs ?? this.packs,
        discountBasisPoints: discountBasisPoints ?? this.discountBasisPoints,
        expiry: expiry ?? this.expiry,
        publicPrice: publicPrice ?? this.publicPrice,
        state: state ?? this.state,
        candidates: candidates ?? this.candidates,
        accepted: accepted ?? this.accepted,
      );

  /// One line of the endpoint's answer.
  factory DraftLine.fromJson(Map<String, dynamic> json, {required String id}) {
    final state = LineState.fromName(json['status']);
    final item = json['item'] is Map
        ? (json['item'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    final candidates = (json['candidates'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(DraftCandidate.fromJson)
            .toList(growable: false) ??
        const <DraftCandidate>[];
    final matched = state == LineState.matched && item['id'] != null;
    return DraftLine(
      id: id,
      said: json['name']?.toString() ?? '',
      barcode: json['barcode']?.toString() ?? '',
      itemId: matched ? item['id'].toString() : '',
      itemName: matched ? item['name']?.toString() ?? '' : '',
      itemNameAr: matched ? item['nameAr']?.toString() ?? '' : '',
      packs: (json['packs'] as num?)?.toInt() ?? 0,
      // The reading carries a percent as a plain number: 15 is 15%.
      discountBasisPoints:
          (((json['discount'] as num?)?.toDouble() ?? 0) * 100).round(),
      expiry: json['expiry']?.toString() ?? '',
      // A resolved line is priced from the catalogue's public price; an
      // unresolved one still shows what the page printed, so he sees a number
      // before he picks.
      publicPrice: matched
          ? moneyFromJson(item['sales']).isZero
              ? moneyFromJson(item['cost'])
              : moneyFromJson(item['sales'])
          : moneyFromJson(json['cost']),
      state: state,
      candidates: candidates,
    );
  }
}

/// The invoice being built, in either way he opens it: by scanning and talking,
/// or by handing over a photo. Nothing here saves anything; the review screen
/// reads [total], [unresolved] and [canSave] and the save happens after he
/// presses.
class InvoiceDraft {
  const InvoiceDraft({
    this.vendorId = '',
    this.vendorName = '',
    this.supplierSaid = '',
    this.lines = const [],
  });

  /// The vendor he chose, or the one the reading suggested and he accepted.
  final String vendorId;
  final String vendorName;

  /// What the page printed as the supplier, kept even when it is not one of
  /// his vendors, so the line he reads is the line on the paper.
  final String supplierSaid;

  final List<DraftLine> lines;

  /// Only the lines he has resolved count. A line waiting for his pick is not
  /// in the total, and the screen says so under it.
  Money get total => lines
      .where((line) => line.isResolved)
      .fold(Money.zero, (sum, line) => sum + line.lineTotal);

  int get unresolved => lines.where((line) => !line.isResolved).length;

  /// The lines he has pressed «اكتب السطر» on: the ones the invoice counts.
  Iterable<DraftLine> get acceptedLines => lines.where((line) => line.accepted);

  int get writtenCount => acceptedLines.length;

  /// The number under the total. Only what he has accepted counts, so the
  /// figure on the screen is the figure that will be saved.
  Money get acceptedTotal => acceptedLines
      .where((line) => line.isResolved)
      .fold(Money.zero, (sum, line) => sum + line.lineTotal);

  /// The line the assistant is writing right now: the first one he has not
  /// accepted. Null when every line is written.
  DraftLine? get currentLine {
    for (final line in lines) {
      if (!line.accepted) return line;
    }
    return null;
  }

  int get awaiting => lines.where((line) => !line.accepted).length;

  int get resolved => lines.length - unresolved;

  /// The save button is dark only when there is something to save and every
  /// line has an item behind it.
  bool get canSave => lines.isNotEmpty && unresolved == 0;

  /// Nothing is saved while a line is still being written: every line has an
  /// item behind it and every line has been accepted by him.
  bool get canSaveAll =>
      lines.isNotEmpty && lines.every((line) => line.accepted && line.isResolved);

  /// He pressed «اكتب السطر»: the line joins the invoice.
  InvoiceDraft acceptLine(String id) {
    final index = lines.indexWhere((line) => line.id == id);
    if (index < 0) return this;
    return withLine(lines[index].copyWith(accepted: true));
  }

  InvoiceDraft withVendor({required String id, required String name}) =>
      InvoiceDraft(
        vendorId: id,
        vendorName: name,
        supplierSaid: supplierSaid,
        lines: lines,
      );

  /// Adds a line, or replaces the one with the same id: the screen writes the
  /// same line again while he corrects the boxes or the discount.
  InvoiceDraft withLine(DraftLine line) {
    final index = lines.indexWhere((row) => row.id == line.id);
    final next = [...lines];
    if (index < 0) {
      next.add(line);
    } else {
      next[index] = line;
    }
    return InvoiceDraft(
      vendorId: vendorId,
      vendorName: vendorName,
      supplierSaid: supplierSaid,
      lines: next,
    );
  }

  /// Lines read while the invoice is already open (a line he spoke) join it
  /// after the ones it has. The prefix keeps their ids from clashing.
  InvoiceDraft appendLines(List<DraftLine> more, {required String idPrefix}) {
    var next = this;
    for (var i = 0; i < more.length; i++) {
      next = next.withLine(more[i].copyWith(id: '$idPrefix-$i'));
    }
    return next;
  }

  InvoiceDraft removeLine(String id) => InvoiceDraft(
        vendorId: vendorId,
        vendorName: vendorName,
        supplierSaid: supplierSaid,
        lines: lines.where((line) => line.id != id).toList(growable: false),
      );

  /// He picked an item for a line that was waiting: it becomes resolved, its
  /// price comes from the catalogue, and it joins the total.
  InvoiceDraft resolveLine(String id, DraftCandidate pick) {
    final index = lines.indexWhere((line) => line.id == id);
    if (index < 0) return this;
    return withLine(lines[index].copyWith(
      itemId: pick.itemId,
      itemName: pick.name,
      itemNameAr: pick.nameAr,
      publicPrice: pick.sales.isZero ? (pick.cost.isZero ? null : pick.cost) : pick.sales,
      state: LineState.matched,
      candidates: const [],
    ));
  }

  /// The endpoint's answer as a draft: the lines it read, the vendor it
  /// suggested, and every line it was not sure about left unresolved.
  factory InvoiceDraft.fromReading(Map<String, dynamic> json) {
    final vendor = json['vendor'] is Map<String, dynamic>
        ? json['vendor'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final suggested =
        vendor['status'] == 'matched' && vendor['item'] is Map<String, dynamic>
            ? vendor['item'] as Map<String, dynamic>
            : const <String, dynamic>{};
    final lines = (json['lines'] as List?) ?? const [];
    return InvoiceDraft(
      vendorId: suggested['id']?.toString() ?? '',
      vendorName: suggested['name']?.toString() ?? '',
      supplierSaid: json['supplier']?.toString() ?? '',
      lines: [
        for (var i = 0; i < lines.length; i++)
          if (lines[i] is Map)
            DraftLine.fromJson(
              (lines[i] as Map).cast<String, dynamic>(),
              id: 'line-$i',
            ),
      ],
    );
  }
}
