import 'dart:io';

import 'package:drift/native.dart';
import 'package:pharma_core/native.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';
import 'sqlite_setup.dart';

/// The same flows, this time against real SQLite through drift, on the same
/// tables the cloud schema uses.
void main() {
  useSystemSqlite();

  late PharmacyDatabase db;
  late DriftPharmacyStore store;
  late SaveSale saveSale;
  late SavePurchase savePurchase;

  setUp(() async {
    db = PharmacyDatabase(NativeDatabase.memory());
    store = DriftPharmacyStore(db);
    for (final item in shelf) {
      await store.upsertItem(item);
    }
    await store.upsertVendor(farmakan);
    saveSale = SaveSale(store: store, clock: () => saleAt);
    savePurchase = SavePurchase(store: store, clock: () => saleAt);
  });

  tearDown(() => db.close());

  SaleRequest sale({String? ticketId}) => SaleRequest(
        ticketId: ticketId,
        shiftId: saleShiftId,
        cashierName: cashier,
        at: saleAt,
        lines: [
          SaleLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 2),
          SaleLineDraft(
              item: itemNamed('كتافلام 50 مجم'), packs: 1, discountBasisPoints: 1000),
          SaleLineDraft(item: itemNamed('فولتارين إيمولجيل'), packs: 1),
        ],
      );

  test('the sale lands in SQLite and reads back as 242.60', () async {
    final result = await saveSale(sale(ticketId: 'T1'));
    expect(result.duplicate, isFalse);

    final stored = await store.ticketById('T1');
    expect(stored, isNotNull);
    expect(stored!.grandTotal, Money.parse('242.60'));
    expect(stored.subtotal, Money.parse('245.00'));
    expect(stored.discount, Money.parse('2.40'));
    expect(stored.lines, hasLength(3));
    expect(stored.lines[1].lineTotal, Money.parse('21.60'));
    expect(stored.date, '2026-12-17');
    expect(await store.ticketCount(date: '2026-12-17'), 1);
  });

  test('replaying the same ticket leaves one row and one stock ledger', () async {
    await saveSale(sale(ticketId: 'T1'));
    final second = await saveSale(sale(ticketId: 'T1'));

    expect(second.duplicate, isTrue);
    expect(await store.ticketCount(), 1);
    expect(await store.stockMovementCount(), 3);
    expect((await store.itemById(1))!.stockPacks, 10);
    expect(await store.movementsFor('sale', 'T1'), hasLength(3));
  });

  test('the ticket goes into the outbox as desktop-shaped JSON', () async {
    await saveSale(sale(ticketId: 'T1'));
    final outbox = await store.pendingOutbox();
    expect(outbox, hasLength(1));
    expect(outbox.single.entity, SyncEntity.ticket);
    expect(outbox.single.entityId, 'T1');
    expect(outbox.single.payload, contains('"grandTotal":242.6'));
  });

  test('ticket numbers continue per day', () async {
    await saveSale(sale(ticketId: 'A'));
    final second = await saveSale(sale(ticketId: 'B'));
    expect(second.ticket.ticketNumber, '2');
  });

  test('the supplier invoice lands in SQLite at 1,613.60', () async {
    final result = await savePurchase(PurchaseRequest(
      vendor: farmakan,
      invoiceCode: '87774',
      at: saleAt,
      lines: [
        PurchaseLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 10),
        PurchaseLineDraft(
            item: itemNamed('كتافلام 50 مجم'),
            packs: 20,
            tradeDiscountBasisPoints: 500),
        PurchaseLineDraft(item: itemNamed('فولتارين إيمولجيل'), packs: 12),
        PurchaseLineDraft(item: itemNamed('سيتال 500 مجم'), packs: 30),
      ],
    ));

    final stored = await store.purchaseById(result.invoice.id);
    expect(stored, isNotNull);
    expect(stored!.grandTotal, Money.parse('1613.60'));
    expect(stored.boxes, 72);
    expect(stored.lines, hasLength(4));
    expect((await store.itemById(1))!.stockPacks, 22);
    expect(await store.stockMovementCount(), 4);
    expect(await store.purchaseCount(), 1);
  });

  test('replaying a supplier invoice does not receive stock twice', () async {
    PurchaseRequest invoice() => PurchaseRequest(
          invoiceId: 'INV-1',
          vendor: farmakan,
          invoiceCode: '87774',
          at: saleAt,
          lines: [
            PurchaseLineDraft(item: itemNamed('سيتال 500 مجم'), packs: 10),
          ],
        );
    await savePurchase(invoice());
    final second = await savePurchase(invoice());

    expect(second.duplicate, isTrue);
    expect(await store.purchaseCount(), 1);
    expect((await store.itemById(4))!.stockPacks, 40);
  });

  test('data survives closing and reopening the file', () async {
    final directory = await Directory.systemTemp.createTemp('pharmacy_test');
    final file = '${directory.path}/pharmacy.sqlite';

    final first = PharmacyDatabase(NativeDatabase(File(file)));
    final firstStore = DriftPharmacyStore(first);
    for (final item in shelf) {
      await firstStore.upsertItem(item);
    }
    await firstStore.upsertVendor(farmakan);
    await SaveSale(store: firstStore, clock: () => saleAt)(sale(ticketId: 'P1'));
    await first.close();

    final second = PharmacyDatabase(NativeDatabase(File(file)));
    final secondStore = DriftPharmacyStore(second);
    final stored = await secondStore.ticketById('P1');
    expect(stored, isNotNull);
    expect(stored!.grandTotal, Money.parse('242.60'));
    expect((await secondStore.itemById(1))!.stockPacks, 10);
    expect(await secondStore.stockMovementCount(), 3);
    await second.close();

    await directory.delete(recursive: true);
  });
}
