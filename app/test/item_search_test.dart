import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/item_search.dart';

/// The rows below are his own, copied out of the shop he is selling on:
/// «ADOL 500MG 24TAB» with its Arabic name, «HALDOL», «STADOL», and the
/// Arabic-only cream. The search has to find them the way he types.
Item _item({
  int id = 1,
  String code = 'I1',
  required String name,
  String? nameAr,
  String? english,
  List<String> barcodes = const [],
}) =>
    Item(
      id: id,
      itemCode: code,
      name: name,
      nameAr: nameAr,
      englishName: english,
      barcodes: barcodes,
      salesPrice: Money.parse('10.00'),
      costPrice: Money.parse('7.00'),
    );

void main() {
  final adol = _item(
    id: 4913,
    code: '6291100080069',
    name: 'ADOL 500MG 24TAB',
    nameAr: 'ادول 500مجم 24 كابلت',
    barcodes: const ['6291100080069'],
  );
  final haldol =
      _item(id: 1503, code: 'I6047', name: 'HALDOL 50MG 1A.');
  final stadol =
      _item(id: 3791, code: 'I13595', name: 'STADOL 2MG 10CC VL.');
  final cream = _item(
    id: 4,
    code: '6223003445089',
    name: 'كريم مينك 125جرام',
    barcodes: const ['6223003445089'],
  );
  final shelf = [adol, haldol, stadol, cream];

  List<String> find(String query) =>
      [for (final i in shelf) if (itemMatchesQuery(i, query)) i.name];

  test('the Latin name, in any case he types it', () {
    expect(find('Adol'), contains('ADOL 500MG 24TAB'));
    expect(find('adol'), contains('ADOL 500MG 24TAB'));
    expect(find('ADOL'), contains('ADOL 500MG 24TAB'));
    expect(find('dol'), contains('HALDOL 50MG 1A.'));
  });

  test('the Arabic name, with or without the hamza', () {
    expect(find('أدول'), contains('ADOL 500MG 24TAB'));
    expect(find('ادول'), contains('ADOL 500MG 24TAB'));
    expect(find('مينك'), contains('كريم مينك 125جرام'));
    // ة and ه are the same letter to a pharmacist typing fast.
    expect(find('كبسوله'), isEmpty);
  });

  test('a barcode typed or scanned into the same box', () {
    expect(find('6291100080069'), ['ADOL 500MG 24TAB']);
    expect(find('6223003445089'), ['كريم مينك 125جرام']);
    // A scan of the printed label can carry a leading zero.
    expect(find('06291100080069'), contains('ADOL 500MG 24TAB'));
  });

  test('his own short code', () {
    expect(find('I13595'), ['STADOL 2MG 10CC VL.']);
    expect(find('i6047'), ['HALDOL 50MG 1A.']);
  });

  test('nothing typed means everything', () {
    expect(find(''), hasLength(4));
    expect(find('   '), hasLength(4));
  });
}
