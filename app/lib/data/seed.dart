import 'package:pharma_core/pharma_core.dart';

/// Puts the demo shelf in an empty database so the app has something to sell.
/// Runs only when the database has no items, never over real data.
Future<void> seedIfEmpty(PharmacyStore store) async {
  final existing = await store.allItems();
  if (existing.isNotEmpty) return;

  final shelf = <Item>[
    Item(
      id: 1,
      itemCode: '100001',
      name: 'أوجمنتين 1 جم',
      commercialName: 'Augmentin 1g',
      category: 'مضاد حيوي',
      parts: 10,
      salesPrice: Money.parse('87.50'),
      costPrice: Money.parse('62.00'),
      stockPacks: 12,
      minStockAlert: 5,
      expiryDate: '2027-09-30',
    ),
    Item(
      id: 2,
      itemCode: '100002',
      name: 'كتافلام 50 مجم',
      commercialName: 'Cataflam 50mg',
      category: 'مسكن',
      parts: 10,
      salesPrice: Money.parse('24.00'),
      costPrice: Money.parse('17.40'),
      stockPacks: 20,
      minStockAlert: 8,
      expiryDate: '2027-03-31',
    ),
    Item(
      id: 3,
      itemCode: '100003',
      name: 'فولتارين إيمولجيل',
      commercialName: 'Voltaren Emulgel',
      category: 'موضعي',
      parts: 10,
      salesPrice: Money.parse('46.00'),
      costPrice: Money.parse('34.00'),
      stockPacks: 8,
      minStockAlert: 4,
      expiryDate: '2027-02-28',
    ),
    Item(
      id: 4,
      itemCode: '100004',
      name: 'سيتال 500 مجم',
      commercialName: 'Cetal 500mg',
      category: 'مسكن',
      parts: 10,
      salesPrice: Money.parse('12.50'),
      costPrice: Money.parse('8.50'),
      stockPacks: 30,
      minStockAlert: 10,
      expiryDate: '2027-01-31',
    ),
  ];
  for (final item in shelf) {
    await store.upsertItem(item);
  }

  await store.upsertVendor(const Vendor(
    id: 1,
    name: 'مكتب فارماكان',
    shortname: 'فارماكان',
    telephone: '01000000000',
    minimumOrder: Money(150000),
    paymentTermsDays: 30,
  ));
}
