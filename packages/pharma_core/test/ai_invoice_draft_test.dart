import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

/// The answer the worker sends, as the app receives it.
Map<String, dynamic> reading() => {
      'ok': true,
      'supplier': 'ابن سينا',
      'vendor': {
        'status': 'matched',
        'item': {'id': 'v1', 'name': 'Ibn Sina Pharma', 'nameAr': 'ابن سينا'},
        'candidates': [
          {'id': 'v1', 'name': 'Ibn Sina Pharma', 'score': 1, 'by': 'name'},
        ],
        'score': 1,
      },
      'lines': [
        {
          'index': 0,
          'name': 'أوجمنتين 1 جم',
          'barcode': '6221048100123',
          'packs': 10,
          'discount': 15,
          'expiry': '06-28',
          'cost': 87,
          'status': 'matched',
          'item': {'id': '1', 'name': 'AUGMENTIN 1GM', 'nameAr': 'أوجمنتين 1 جم', 'cost': 70, 'sales': 102.35, 'packs': 16},
          'candidates': [],
          'score': 1,
        },
        {
          'index': 1,
          'name': 'بنادول اكسترا',
          'barcode': '',
          'packs': 5,
          'discount': 0,
          'expiry': '09-27',
          'cost': 42,
          'status': 'matched',
          'item': {'id': '3', 'name': 'PANADOL EXTRA', 'nameAr': 'بنادول اكسترا', 'cost': 30, 'sales': 42, 'packs': 20},
          'candidates': [],
          'score': 1,
        },
        {
          'index': 2,
          'name': 'سيفوتاكس 1 جم',
          'barcode': '',
          'packs': 3,
          'discount': 10,
          'expiry': '06-28',
          'cost': 65,
          'status': 'candidates',
          'item': null,
          'candidates': [
            {'id': '5', 'name': 'CEFOTAX 1GM VIAL', 'nameAr': 'سيفوتاكس 1 جم', 'cost': 45, 'sales': 55, 'packs': 1, 'score': 0.9, 'by': 'name'},
            {'id': '6', 'name': 'CEFOTAX 500MG VIAL', 'nameAr': 'سيفوتاكس 500 مجم', 'cost': 38, 'packs': 1, 'score': 0.86, 'by': 'fuzzy'},
          ],
          'score': 0.9,
        },
      ],
      'counts': {'lines': 3, 'matched': 2, 'candidates': 1, 'unsure': 0},
    };

void main() {
  test('a reading becomes a draft with the vendor it suggested', () {
    final draft = InvoiceDraft.fromReading(reading());
    expect(draft.vendorId, 'v1');
    expect(draft.vendorName, 'Ibn Sina Pharma');
    expect(draft.supplierSaid, 'ابن سينا');
    expect(draft.lines.length, 3);
    expect(draft.lines[0].isResolved, isTrue);
    expect(draft.lines[2].isResolved, isFalse, reason: 'candidates are never picked for him');
    expect(draft.lines[2].candidates.length, 2);
  });

  test('the discount comes off the box, and the line is the boxes times it', () {
    final draft = InvoiceDraft.fromReading(reading());
    // The base is سعر الجمهور 102.35, not the cost 70.00: less 15% is 87.00 a
    // box, ten boxes is 870.00.
    expect(draft.lines[0].boxNet, const Money(8700));
    expect(draft.lines[0].lineTotal, const Money(87000));
    // 42.00 a box, five boxes: the public price again, not the 30.00 cost.
    expect(draft.lines[1].lineTotal, const Money(21000));
  });

  test('a line waiting for his pick is not in the total, and says so', () {
    final draft = InvoiceDraft.fromReading(reading());
    expect(draft.total, const Money(108000), reason: '870.00 + 210.00 only');
    expect(draft.unresolved, 1);
    expect(draft.resolved, 2);
    expect(draft.canSave, isFalse);
  });

  test('the total is exactly the sum of the lines it counts', () {
    final draft = InvoiceDraft.fromReading(reading());
    final sum = draft.lines
        .where((line) => line.isResolved)
        .fold(Money.zero, (total, line) => total + line.lineTotal);
    expect(draft.total, sum);
  });

  test('picking an item resolves the line, prices it from the catalogue and joins the total', () {
    final draft = InvoiceDraft.fromReading(reading());
    final pick = draft.lines[2].candidates.first;
    final after = draft.resolveLine('line-2', pick);
    final line = after.lines[2];
    expect(line.isResolved, isTrue);
    expect(line.itemId, '5');
    expect(line.candidates, isEmpty);
    // 55.00 سعر جمهور less the 10% he said, three boxes.
    expect(line.boxNet, const Money(4950));
    expect(line.lineTotal, const Money(14850));
    expect(after.unresolved, 0);
    expect(after.canSave, isTrue);
    expect(after.total, const Money(122850), reason: '1080.00 + 148.50');
  });

  test('the same line written again replaces it, it does not double', () {
    final draft = InvoiceDraft.fromReading(reading());
    final twice = draft.withLine(draft.lines[1].copyWith(packs: 7));
    expect(twice.lines.length, 3);
    expect(twice.lines[1].packs, 7);
    expect(twice.total, const Money(116400), reason: '870.00 + 7 x 42.00');
  });

  test('removing a line takes its money with it', () {
    final draft = InvoiceDraft.fromReading(reading());
    final without = draft.removeLine('line-1');
    expect(without.lines.length, 2);
    expect(without.total, const Money(87000));
  });

  test('an empty reading cannot be saved and has no total', () {
    final draft = InvoiceDraft.fromReading({'ok': true, 'lines': []});
    expect(draft.lines, isEmpty);
    expect(draft.total, Money.zero);
    expect(draft.canSave, isFalse);
  });

  test('a supplier that is not one of his vendors is kept as it was printed', () {
    final draft = InvoiceDraft.fromReading({
      'ok': true,
      'supplier': 'مورد مش عندي',
      'vendor': {'status': 'unsure', 'item': null, 'candidates': []},
      'lines': [],
    });
    expect(draft.vendorId, isEmpty);
    expect(draft.supplierSaid, 'مورد مش عندي');
    expect(draft.canSave, isFalse);
  });

  test('a discount written as 7.5 is kept as seven and a half percent', () {
    final line = DraftLine.fromJson({
      'name': 'زنك',
      'packs': 2,
      'discount': 7.5,
      'cost': 100,
      'status': 'matched',
      'item': {'id': '9', 'name': 'ZINC', 'cost': 60, 'sales': 100},
    }, id: 'x');
    expect(line.discountBasisPoints, 750);
    expect(line.boxNet, const Money(9250), reason: '100.00 less 7.5% is 92.50');
    expect(line.lineTotal, const Money(18500));
  });

  // p6: the assistant writes one line at a time and he presses «اكتب السطر».
  // A line that is still being written is not in the invoice and not in the
  // number under it.

  test('a line the assistant just wrote is not in the total yet', () {
    final draft = InvoiceDraft.fromReading(reading());
    expect(draft.lines.every((line) => !line.accepted), isTrue);
    expect(draft.acceptedTotal, Money.zero);
    expect(draft.writtenCount, 0);
    expect(draft.awaiting, draft.lines.length);
    expect(draft.canSaveAll, isFalse, reason: 'nothing is written until he says so');
    expect(draft.total, const Money(108000),
        reason: 'the reading still knows what the invoice adds up to');
  });

  test('accepting a line puts it in the total and moves to the next one', () {
    final draft = InvoiceDraft.fromReading(reading());
    expect(draft.currentLine?.id, 'line-0');
    final first = draft.acceptLine('line-0');
    expect(first.acceptedTotal, const Money(87000));
    expect(first.writtenCount, 1);
    expect(first.currentLine?.id, 'line-1',
        reason: 'the cursor moves to the next line he has not written');
    var all = first;
    for (final line in first.lines.skip(1)) {
      all = all.acceptLine(line.id);
    }
    expect(all.currentLine, isNull);
    expect(all.canSaveAll, isFalse,
        reason: 'line 2 is only candidates: nothing is saved while it has no item');
    final picked = all.resolveLine('line-2', all.lines[2].candidates.first);
    expect(picked.acceptedTotal, picked.total,
        reason: 'the figure on the screen is the figure that will be saved');
    expect(picked.canSaveAll, isTrue);
  });

  test('a line with no item cannot be written, so the save stays closed', () {
    final draft = InvoiceDraft.fromReading({
      'lines': [
        {'name': 'حاجة', 'packs': 1, 'cost': 10, 'status': 'unsure', 'candidates': []},
      ],
    });
    final accepted = draft.acceptLine('line-0');
    expect(accepted.writtenCount, 1);
    expect(accepted.acceptedTotal, Money.zero, reason: 'a line with no item has no money');
    expect(accepted.canSaveAll, isFalse);
  });
}
