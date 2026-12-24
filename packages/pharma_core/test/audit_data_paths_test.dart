import 'package:drift/native.dart';
import 'package:pharma_core/native.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';
import 'sqlite_setup.dart';

/// Pass three of the audit: the write paths, on real SQLite.
///
/// The one rule every screen depends on: what the shelf says is what the
/// ledger says. If a sale, a purchase, a return or a count can move one and
/// not the other, the app will show him a number that is wrong without
/// saying so.
void main() {
  useSystemSqlite();

  late PharmacyDatabase db;
  late DriftPharmacyStore store;

  setUp(() async {
    db = PharmacyDatabase(NativeDatabase.memory());
    store = DriftPharmacyStore(db);
    await store.upsertVendor(farmakan);
    // Every item starts empty and gets its opening balance as a movement, so
    // the shelf and the ledger can be compared from zero.
    for (final item in shelf) {
      await store.upsertItem(item.copyWith(stockPacks: 0, stockUnits: 0));
      await store.applyStockDeltas([
        StockDelta(itemId: item.id, packsDelta: item.stockPacks, unitsDelta: 0),
      ]);
      await store.recordStockMovements([
        StockMovement(
          id: 'open-${item.id}',
          itemId: item.id,
          refType: 'open',
          refId: 'open',
          packsDelta: item.stockPacks,
          unitsDelta: 0,
          at: '2026-11-01T09:00:00',
          reason: 'رصيد افتتاحي',
        ),
      ]);
    }
  });

  tearDown(() => db.close());

  /// Every strip the ledger has ever moved for an item.
  Future<int> ledgerStrips(int itemId) async {
    final rows = await store.movementsForItem(itemId);
    final item = (await store.itemById(itemId))!;
    var total = 0;
    for (final m in rows) {
      total += m.packsDelta * item.parts + m.unitsDelta;
    }
    return total;
  }

  test('shelf equals ledger after opening, purchase, sale, return and count',
      () async {
    final item = itemNamed('أوجمنتين 1 جم');
    final before = (await store.itemById(item.id))!;
    print('PATH opening: shelf=${before.stripsOnHand} '
        'ledger=${await ledgerStrips(item.id)}');
    expect(before.stripsOnHand, await ledgerStrips(item.id));

    final purchase = await SavePurchase(store: store, clock: () => saleAt)(
      PurchaseRequest(
        vendor: farmakan,
        invoiceCode: 'P-1',
        at: saleAt,
        lines: [PurchaseLineDraft(item: before, packs: 5)],
      ),
    );
    var now = (await store.itemById(item.id))!;
    print('PATH purchase: shelf=${now.stripsOnHand} '
        'ledger=${await ledgerStrips(item.id)} '
        'total=${purchase.invoice.grandTotal.plain}');
    expect(now.stripsOnHand, await ledgerStrips(item.id));

    final saved = await SaveSale(store: store, clock: () => saleAt)(SaleRequest(
      ticketId: 'T-1',
      shiftId: saleShiftId,
      cashierName: cashier,
      at: saleAt,
      lines: [SaleLineDraft(item: now, packs: 2, units: 3)],
    ));
    now = (await store.itemById(item.id))!;
    print('PATH sale: shelf=${now.stripsOnHand} '
        'ledger=${await ledgerStrips(item.id)} '
        'total=${saved.ticket.grandTotal.plain}');
    expect(now.stripsOnHand, await ledgerStrips(item.id));

    final returned = await ReturnSale(store: store, clock: () => saleAt)('T-1',
        lineIndexes: [0]);
    now = (await store.itemById(item.id))!;
    print('PATH return: shelf=${now.stripsOnHand} '
        'ledger=${await ledgerStrips(item.id)} '
        'returned=${returned.grandTotal.plain}');
    expect(now.stripsOnHand, await ledgerStrips(item.id));

    await store.inTransaction(() async {
      await store.applyStockDeltas([
        StockDelta(itemId: item.id, packsDelta: -2, unitsDelta: 0),
      ]);
      await store.recordStockMovements([
        StockMovement(
          id: 'adjust-1',
          itemId: item.id,
          refType: 'adjust',
          refId: 'count-1',
          packsDelta: -2,
          unitsDelta: 0,
          at: '2026-11-02T20:00:00',
          reason: 'جرد',
        ),
      ]);
    });
    now = (await store.itemById(item.id))!;
    print('PATH count: shelf=${now.stripsOnHand} '
        'ledger=${await ledgerStrips(item.id)}');
    expect(now.stripsOnHand, await ledgerStrips(item.id));

    for (final row in await store.allItems()) {
      expect(row.stripsOnHand, greaterThanOrEqualTo(0),
          reason: '${row.name} went negative');
    }
  });

  test('a refused sale writes nothing: no ticket, no movement, no stock',
      () async {
    final item = itemNamed('كتافلام 50 مجم');
    final ticketsBefore =
        (await store.ticketsBetween('2026-01-01', '2027-01-01')).length;
    final shelfBefore = (await store.itemById(item.id))!.stripsOnHand;
    final movementsBefore = (await store.movementsForItem(item.id)).length;

    Object? refused;
    try {
      await SaveSale(store: store, clock: () => saleAt)(SaleRequest(
        ticketId: 'EMPTY-1',
        shiftId: saleShiftId,
        cashierName: cashier,
        at: saleAt,
        lines: const [],
      ));
    } catch (error) {
      refused = error;
    }
    final ticketsAfter =
        (await store.ticketsBetween('2026-01-01', '2027-01-01')).length;
    print('PATH refused sale: threw=${refused.runtimeType} '
        'tickets $ticketsBefore->$ticketsAfter '
        'shelf $shelfBefore->${(await store.itemById(item.id))!.stripsOnHand}');
    expect(refused, isNotNull, reason: 'an empty sale is refused');
    expect(ticketsAfter, ticketsBefore);
    expect((await store.itemById(item.id))!.stripsOnHand, shelfBefore);
    expect((await store.movementsForItem(item.id)).length, movementsBefore);
  });

  test('the same supplier invoice number twice', () async {
    final item = itemNamed('سيتال 500 مجم');
    final save = SavePurchase(store: store, clock: () => saleAt);
    await save(PurchaseRequest(
      vendor: farmakan,
      invoiceCode: 'DUP-1',
      at: saleAt,
      lines: [PurchaseLineDraft(item: item, packs: 2)],
    ));
    final shelfOnce = (await store.itemById(item.id))!.stripsOnHand;
    Object? second;
    try {
      await save(PurchaseRequest(
        vendor: farmakan,
        invoiceCode: 'DUP-1',
        at: saleAt,
        lines: [PurchaseLineDraft(item: item, packs: 2)],
      ));
    } catch (error) {
      second = error;
    }
    final shelfTwice = (await store.itemById(item.id))!.stripsOnHand;
    final invoices = await store.purchasesBetween('2026-01-01', '2027-01-01');
    print('PATH duplicate invoice: threw=${second.runtimeType} '
        'shelf $shelfOnce->$shelfTwice invoices=${invoices.length} '
        'ledger=${await ledgerStrips(item.id)}');
    expect(shelfTwice, await ledgerStrips(item.id));
  });
}
