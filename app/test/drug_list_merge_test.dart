import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';

/// The three promises the merge makes, pinned: the shelf does not shrink, the
/// stock and the prices do not move, and a barcode he already has is never
/// overwritten by a file.
void main() {
  Item item({
    required int id,
    required String name,
    String? nameAr,
    String? company,
    List<String> barcodes = const [],
    int packs = 5,
    int sale = 4500,
    int cost = 2963,
  }) =>
      Item(
        id: id,
        itemCode: 'I$id',
        name: name,
        nameAr: nameAr,
        company: company,
        barcodes: barcodes,
        parts: 1,
        salesPrice: Money(sale),
        costPrice: Money(cost),
        stockPacks: packs,
        minStockAlert: 10,
        expiryDate: '2027-03-28',
      );

  DrugRow row({
    int line = 2,
    String en = '',
    String ar = '',
    String barcode = '',
    String company = '',
    String substance = '',
    String category = '',
    String form = '',
  }) =>
      DrugRow(
        line: line,
        englishName: en,
        arabicName: ar,
        previousPrice: '',
        price: '',
        activeSubstance: substance,
        category: category,
        company: company,
        form: form,
        barcode: barcode,
      );

  test('a barcode match fills the empty fields and nothing else', () {
    final items = [
      item(id: 1, name: 'IVYPRONT 120ML SYP', barcodes: ['6224009387014']),
      item(id: 2, name: 'ASPOCID 75MG 20T', barcodes: ['6221000000010']),
    ];
    final rows = [
      row(
        en: 'ivypront 120 ml syrup',
        ar: 'ايفيبرونت 120 مل شراب',
        barcode: '6224009387014',
        company: 'Medical Union',
        substance: 'ivy leaf extract',
        category: 'respiratory',
        form: 'syrup',
      ),
    ];
    final plan = planDrugListMerge(items, rows);

    expect(plan.fills.length, 1);
    expect(plan.matchedByBarcode, 1);
    final fill = plan.fills.single;
    expect(fill.itemId, 1);
    expect(fill.fields['company'], 'Medical Union');
    expect(fill.fields['nameAr'], 'ايفيبرونت 120 مل شراب');
    expect(fill.fields['form'], 'syrup');
    // Nothing he already had is in the plan.
    expect(fill.fields.containsKey('name'), isFalse);
    expect(fill.fields.containsKey('salesPrice'), isFalse);
    expect(fill.fields.containsKey('barcodes'), isFalse);
  });

  test('the shelf, the stock and the prices are untouched', () {
    final items = [
      item(id: 1, name: 'IVYPRONT 120ML SYP', barcodes: ['6224009387014'], packs: 2),
    ];
    final rows = [
      row(en: 'ivypront', barcode: '6224009387014', company: 'X', form: 'syrup'),
    ];
    final plan = planDrugListMerge(items, rows);
    final after = applyMergeFill(items.single, plan.fills.single);

    expect(after.id, items.single.id);
    expect(after.name, items.single.name, reason: 'his name stays');
    expect(after.stockPacks, 2, reason: 'the boxes on the shelf do not move');
    expect(after.stockUnits, items.single.stockUnits);
    expect(after.salesPrice, items.single.salesPrice, reason: 'his price is his');
    expect(after.costPrice, items.single.costPrice);
    expect(after.parts, items.single.parts);
    expect(after.expiryDate, '2027-03-28', reason: 'the expiry is not in the file');
    expect(after.company, 'X', reason: 'the empty field was filled');
  });

  test('a barcode he already has is never replaced', () {
    final items = [
      item(id: 1, name: 'A', barcodes: ['1111111111111']),
    ];
    final rows = [
      row(en: 'a', barcode: '2222222222222', company: 'Y'),
    ];
    // Matched by name, and the file carries a different barcode.
    final plan = planDrugListMerge(items, rows);
    for (final fill in plan.fills) {
      expect(fill.fields.containsKey('barcode'), isFalse);
    }
    if (plan.fills.isNotEmpty) {
      final after = applyMergeFill(items.single, plan.fills.single);
      expect(after.barcodes, ['1111111111111']);
    }
  });

  test('a name that agrees but a pack that does not is left for him', () {
    final items = [item(id: 1, name: 'ALKANAZOLE 150MG 2TAB')];
    final rows = [row(en: 'alkanazole 150mg 1 caps', company: 'Z')];
    final plan = planDrugListMerge(items, rows);
    expect(plan.fills, isEmpty, reason: 'nothing is written on a guess');
    expect(plan.ambiguous, 1);
  });

  test('the file is read through its quoting, not split on commas', () {
    const csv = '1,"a, b 20 tab",عربي,24,40,substance,x.png,cat,comp,tablet,2,'
        '6221000000010,oral,"long text, with commas\nand a line break",0,0,0,,,,,\n'
        '2,second 10 cap,ثاني,,20,,,cat2,comp2,capsule,1,6221000003295,oral,,,,,,,\n';
    final rows = parseDrugList(csv);
    expect(rows.length, 2);
    expect(rows.first.englishName, 'a, b 20 tab');
    expect(rows.first.barcode, '6221000000010');
    expect(rows.first.company, 'comp');
    expect(rows.last.arabicName, 'ثاني');
  });
}
