import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

Item item({
  required int id,
  required String name,
  String? nameAr,
  String? englishName,
  List<String> barcodes = const [],
  int sales = 0,
  String? form,
}) =>
    Item(
      id: id,
      itemCode: 'c$id',
      name: name,
      nameAr: nameAr,
      englishName: englishName,
      barcodes: barcodes,
      salesPrice: Money(sales),
      costPrice: Money.zero,
      form: form,
    );

DrugRow row({
  int line = 2,
  String en = '',
  String ar = '',
  String barcode = '',
  String price = '',
}) =>
    DrugRow(
      line: line,
      englishName: en,
      arabicName: ar,
      previousPrice: '',
      price: price,
      activeSubstance: 'sub',
      category: 'cat',
      company: 'co',
      form: 'tab',
      barcode: barcode,
    );

void main() {
  group('a name is read the same way in both scripts', () {
    test('alef and ta-marbuta and tashkeel fold together', () {
      expect(readName('أوجمنتين').base, readName('اوجمنتين').base);
      expect(readName('أوجمنتين').base, 'اوجمنتين');
      expect(readName('كَتَافْلام').base, 'كتافلام');
      expect(readName('قطارة').base, readName('قطاره').base);
    });

    test('strength and pack come out separately from the name', () {
      final parts = readName('AUGMENTIN 1GM 20 TAB');
      expect(parts.base, 'augmentin');
      expect(parts.strength, '1gm');
      expect(parts.pack, '20');
      final arabic = readName('اوجمنتين 1 جم 20 قرص');
      expect(arabic.strength, '1جم');
      expect(arabic.pack, '20');
    });
  });

  group('the medicine may not be guessed', () {
    test('a different pack is refused, not merged', () {
      final plan = planSmartMerge(
        [item(id: 1, name: 'AUGMENTIN 1GM 20 TAB')],
        [row(en: 'augmentin 1gm 10 tab')],
      );
      expect(plan.fills, isEmpty);
      expect(plan.refusedPack, 1);
      expect(plan.matchedByName, 0);
    });

    test('a different strength is refused, not merged', () {
      final plan = planSmartMerge(
        [item(id: 1, name: 'PANADOL 500MG 20 TAB')],
        [row(en: 'panadol 1gm 20 tab')],
      );
      expect(plan.fills, isEmpty);
      expect(plan.refusedStrength, 1);
    });

    test('a missing pack on the file side is still a match', () {
      final plan = planSmartMerge(
        [item(id: 1, name: 'PANADOL 500MG 20 TAB')],
        [row(en: 'panadol 500mg')],
      );
      expect(plan.fills.single.itemId, 1);
      expect(plan.refused, isEmpty);
    });

    test('a model number in the name keeps two products apart', () {
      final plan = planSmartMerge(
        [item(id: 1, name: 'LUNA ROUGE G01 CREAM')],
        [row(en: 'luna rouge g02 cream')],
      );
      expect(plan.fills, isEmpty);
      expect(plan.refusedCode, 1);
    });

    test('«50 TAB» is a pack of fifty, not a dose, so it is not merged', () {
      // The name says fifty tablets; the file says fifty milligrams in ten.
      // Reading one as the other is how a shelf gets the wrong box.
      final plan = planSmartMerge(
        [item(id: 1, name: 'KETOFAN 50 TAB')],
        [row(en: 'ketofan 50mg 10 tab')],
      );
      expect(plan.fills, isEmpty);
      expect(plan.refusedPack, 1);
    });

    test('an Arabic name alone is enough to match', () {
      final plan = planSmartMerge(
        [item(id: 1, name: 'KETOFAN', nameAr: 'كتافلام 50 مجم 20 قرص')],
        [row(en: 'ketofan 50mg 20 tab', ar: 'كتافلام 50 مجم 20 قرص')],
      );
      expect(plan.fills.single.itemId, 1);
    });
  });

  group('the strict pass keeps a doubt out of the shelf', () {
    test('a pack named on one side only is a doubt, not a match', () {
      final loose = planSmartMerge(
        [item(id: 1, name: 'PANADOL 500MG 20 TAB')],
        [row(en: 'panadol 500mg')],
      );
      expect(loose.fills.single.itemId, 1);
      final strict = planSmartMerge(
        [item(id: 1, name: 'PANADOL 500MG 20 TAB')],
        [row(en: 'panadol 500mg')],
        strictness: MergeStrictness.strict,
      );
      expect(strict.fills, isEmpty);
      expect(strict.refusedMissing, 1);
    });

    test('a syrup and a tablet are two different things', () {
      final strict = planSmartMerge(
        [item(id: 1, name: 'ZADITEN 1MG 30 ML', form: 'Syrup')],
        [row(en: 'zaditen 1mg 30ml', ar: 'زاديتن 1 مجم 30 مل')],
        strictness: MergeStrictness.strict,
      );
      expect(strict.fills, isEmpty);
      expect(strict.refusedForm, 1);
    });

    test('a form written differently on the two sides still agrees', () {
      expect(foldForm('Tab.'), foldForm('tablet'));
      expect(foldForm('اقراص'), 'tablet');
      expect(foldForm('Cream'), 'cream');
    });

    test('a barcode the file gives two disagreeing rows is refused', () {
      final strict = planSmartMerge(
        [item(id: 1, name: 'X 5MG 10 TAB', barcodes: ['999'])],
        [
          row(en: 'x 5mg 10 tab', barcode: '999'),
          row(line: 3, en: 'y 5mg 10 tab', barcode: '999'),
        ],
        strictness: MergeStrictness.strict,
      );
      expect(strict.fills, isEmpty);
      expect(strict.refusedBarcode, 1);
    });
  });

  group('the barcode', () {
    test('his own stays, the file code is added beside it', () {
      final plan = planSmartMerge(
        [item(id: 1, name: 'X 5MG 10 TAB', barcodes: ['111'])],
        [row(en: 'x 5mg 10 tab', barcode: '222')],
      );
      expect(plan.barcodes.single.code, '222');
    });

    test('a code he already has is not added twice', () {
      final plan = planSmartMerge(
        [item(id: 1, name: 'X 5MG 10 TAB', barcodes: ['222'])],
        [row(en: 'x 5mg 10 tab', barcode: '222')],
      );
      expect(plan.barcodes, isEmpty);
    });

    test('a code the file gives two rows is handed to nobody', () {
      final plan = planSmartMerge(
        [
          item(id: 1, name: 'X 5MG 10 TAB'),
          item(id: 2, name: 'Y 5MG 10 TAB'),
        ],
        [
          row(en: 'x 5mg 10 tab', barcode: '999'),
          row(line: 3, en: 'y 5mg 10 tab', barcode: '999'),
        ],
      );
      expect(plan.barcodes, isEmpty);
    });
  });

  group('what the shelf becomes', () {
    test('stock, cost and code never move; the price only goes up', () {
      final shelf = [
        Item(
          id: 1,
          itemCode: 'c1',
          name: 'PANADOL 500MG 20 TAB',
          barcodes: const ['111'],
          salesPrice: const Money(1000),
          costPrice: const Money(700),
          stockPacks: 4,
          stockUnits: 3,
          minStockAlert: 2,
          parts: 10,
        ),
      ];
      final plan = planSmartMerge(shelf, [row(en: 'panadol 500mg 20 tab', barcode: '222', price: '12.50')]);
      final outcome = applySmartMerge(shelf, plan);
      final after = outcome.changed.single;
      expect(after.stockPacks, 4);
      expect(after.stockUnits, 3);
      expect(after.costPrice, const Money(700));
      expect(after.itemCode, 'c1');
      expect(after.salesPrice, const Money(1250));
      expect(after.barcodes, ['111', '222']);
      expect(outcome.pricesRaised, 1);
    });

    test('a lower file price is not written', () {
      final shelf = [
        Item(
          id: 1,
          itemCode: 'c1',
          name: 'PANADOL 500MG 20 TAB',
          salesPrice: const Money(2000),
          costPrice: Money.zero,
        ),
      ];
      final plan = planSmartMerge(shelf, [row(en: 'panadol 500mg 20 tab', price: '12.50')]);
      final outcome = applySmartMerge(shelf, plan);
      expect(outcome.pricesRaised, 0);
      expect(outcome.changed.single.salesPrice, const Money(2000));
    });

    test('a refused item is marked with a wire name he can read back', () {
      final shelf = [
        Item(
          id: 7,
          itemCode: 'c7',
          name: 'PANADOL 500MG 20 TAB',
          salesPrice: Money.zero,
          costPrice: Money.zero,
        ),
      ];
      final plan = planSmartMerge(
        shelf,
        [row(en: 'panadol 1gm 20 tab')],
        strictness: MergeStrictness.strict,
      );
      final outcome = applySmartMerge(shelf, plan);
      expect(outcome.reviewMarked, 1);
      expect(outcome.changed.single.matchState, 'review.strength');
      expect(isReviewMark(outcome.changed.single.matchState), isTrue);
      expect(reviewLabelAr('review.strength'), 'التركيز مختلف');
    });

    test('running it twice writes nothing the second time', () {
      final shelf = [
        Item(
          id: 1,
          itemCode: 'c1',
          name: 'PANADOL 500MG 20 TAB',
          salesPrice: Money.zero,
          costPrice: Money.zero,
        ),
      ];
      final rows = [row(en: 'panadol 500mg 20 tab', price: '5.00')];
      final first = applySmartMerge(shelf, planSmartMerge(shelf, rows));
      final second = applySmartMerge(first.changed, planSmartMerge(first.changed, rows));
      expect(second.filledItems, 0);
      expect(second.changed.every((i) => !isReviewMark(i.matchState)), isTrue);
    });

    test('the written name is one clean line', () {
      expect(tidyEnglish('  augmentin   1gm\n20 tab '), 'AUGMENTIN 1GM 20 TAB');
      expect(tidyText('  كتافلام   50  مجم '), 'كتافلام 50 مجم');
    });
  });

  group('the price', () {
    test('is reported, never written', () {
      final plan = planSmartMerge(
        [item(id: 1, name: 'X 5MG 10 TAB', sales: 1000)],
        [row(en: 'x 5mg 10 tab', price: '12.50')],
      );
      expect(plan.prices.single.his, const Money(1000));
      expect(plan.prices.single.file, const Money(1250));
      expect(plan.priceHigher, 1);
      expect(plan.byField.containsKey('salesPrice'), isFalse);
    });

    test('a zero price on the shelf counts as empty, not as a price', () {
      final plan = planSmartMerge(
        [item(id: 1, name: 'X 5MG 10 TAB')],
        [row(en: 'x 5mg 10 tab', price: '9.00')],
      );
      expect(plan.priceEmpty, 1);
    });
  });
}
