import 'dart:io';

import 'package:drift/native.dart';
import 'package:pharma_core/native.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharma_core/src/db/database.dart' show PharmacyDatabase;
import 'package:pharma_core/src/store/drift_store.dart';
import 'package:test/test.dart';

import 'fixtures.dart';
import 'sqlite_setup.dart';

/// Every screen that says «اتحفظ» has to mean it: the row must be in the file
/// on the disk, not only in the open connection. This writes through each save
/// path the screens use, closes the database the way a phone kills the app,
/// opens the same file again with a new connection, and reads every one of
/// them back.
///
/// A save that only lives in memory passes every test that reads it back on the
/// same connection, and loses his work the moment the app is closed.
PharmacyDatabase _openAt(String directory) =>
    PharmacyDatabase(NativeDatabase(File('$directory/pharmacy.sqlite')));

void main() {
  useSystemSqlite();

  test('every save is on the disk before the screen says it saved', () async {
    final dir = Directory.systemTemp.createTempSync('commit-proof');
    addTearDown(() => dir.deleteSync(recursive: true));

    final first = _openAt(dir.path);
    final store = DriftPharmacyStore(first);
    for (final item in shelf) {
      await store.upsertItem(item);
    }
    await store.upsertVendor(farmakan);

    // 1. The counter: a sale.
    final sale = await SaveSale(store: store, clock: () => saleAt)(SaleRequest(
      ticketId: 'C1',
      shiftId: saleShiftId,
      cashierName: cashier,
      at: saleAt,
      lines: [
        SaleLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 2),
        SaleLineDraft(
            item: itemNamed('كتافلام 50 مجم'), packs: 1, discountBasisPoints: 1000),
      ],
    ));
    expect(sale.duplicate, isFalse);

    // 2. The supplier invoice.
    await SavePurchase(store: store, clock: () => saleAt)(PurchaseRequest(
      vendor: farmakan,
      invoiceCode: 'C-INV',
      at: saleAt,
      lines: [PurchaseLineDraft(item: itemNamed('فولتارين إيمولجيل'), packs: 4)],
    ));

    // 3. The item sheet: a price and a code he typed.
    final edited = itemNamed('فولتارين إيمولجيل')
        .copyWith(salesPrice: Money(5100), itemCode: 'HIS-EDIT');
    await store.upsertItem(edited);

    // 4. The count: a correction and its movement.
    await store.applyStockDeltas([
      StockDelta(itemId: edited.id, packsDelta: -1, unitsDelta: 0),
    ]);
    await store.recordStockMovements([
      StockMovement(
        id: 'count:C1:1',
        itemId: edited.id,
        refType: 'adjust',
        refId: 'count:C1',
        packsDelta: -1,
        unitsDelta: 0,
        at: saleAt.toIso8601String(),
        reason: 'جرد',
      ),
    ]);

    // 5. The drawer: a closed shift and an expense out of it.
    await store.insertShiftIfAbsent(Shift(
      id: 'shift-C1',
      number: 7,
      date: '2026-12-17',
      openedAt: '2026-12-17T09:00:00',
      closedAt: '2026-12-17T23:00:00',
      cashierName: cashier,
      sales: Money(24260),
      returns: Money.zero,
      expenses: Money(2500),
      expected: Money(21760),
      counted: Money(21760),
      opening: Money(30000),
    ));
    await store.insertExpenseIfAbsent(Expense(
      id: 'exp-C1',
      date: '2026-12-17',
      time: '18:00',
      amount: Money(2500),
      kind: 'transport',
      note: 'توصيل',
    ));

    // 6. A customer, a supplier edit, a shortage note, a setting.
    await store.upsertCustomer(
        const Customer(id: 1, name: 'أم أحمد', phone: '01000000000'));
    await store.upsertVendor(Vendor(
      id: farmakan.id,
      name: farmakan.name,
      shortname: farmakan.shortname,
      telephone: '0222222222',
      tradeDiscountBasisPoints: farmakan.tradeDiscountBasisPoints,
      extraDiscountBasisPoints: farmakan.extraDiscountBasisPoints,
    ));
    await store.insertShortageNoteIfAbsent(ShortageNote(
      id: 'note-C1',
      date: '2026-12-17',
      time: '12:00',
      name: 'أوجمنتين 1 جم',
      quantity: 2,
    ));
    await store.setAppSetting('label.default', 'الستيكر الصغير');

    // A note he deleted must stay deleted, or the screen would bring it back.
    await store.insertShortageNoteIfAbsent(ShortageNote(
      id: 'note-C2',
      date: '2026-12-17',
      time: '12:30',
      name: 'حاجة اتشالت',
    ));
    await store.deleteShortageNote('note-C2');

    final soldBefore = (await store.ticketById('C1'))!.grandTotal;
    final shelfBefore = {
      for (final item in await store.allItems()) item.id: item.stockPacks
    };

    // The phone closes the app: the connection goes, the file stays.
    await first.close();

    // A new launch, a new connection, the same file.
    final second = _openAt(dir.path);
    addTearDown(second.close);
    final reopened = DriftPharmacyStore(second);

    final ticket = await reopened.ticketById('C1');
    expect(ticket, isNotNull, reason: 'the sale survived the close');
    expect(ticket!.grandTotal, soldBefore, reason: 'same money on the ticket');
    expect(ticket.lines.length, 2, reason: 'both lines survived');

    final invoices = await reopened.purchasesBetween('2026-12-17', '2026-12-17');
    expect(invoices.length, 1, reason: 'the supplier invoice survived');
    final invoice = await reopened.purchaseById(invoices.single.id);
    expect(invoice!.invoiceCode, 'C-INV', reason: 'the number he wrote on it');
    expect(invoice.lines.length, 1, reason: 'its line survived');

    final item = await reopened.itemById(edited.id);
    expect(item!.salesPrice, Money(5100), reason: 'the price he set');
    expect(item.itemCode, 'HIS-EDIT', reason: 'the code he typed');
    expect(await reopened.stockMovementCount(), 4,
        reason: 'two sales, one purchase line, one count: every movement is a row');

    final shifts = await reopened.closedShifts(limit: 5);
    expect(shifts.map((s) => s.id), contains('shift-C1'), reason: 'the drawer closed');
    final expenses = await reopened.expensesBetween('2026-12-17', '2026-12-17');
    expect(expenses.map((e) => e.id), contains('exp-C1'), reason: 'the cash out');

    expect((await reopened.customerById(1))!.name, 'أم أحمد');
    expect((await reopened.vendorById(farmakan.id))!.telephone, '0222222222');
    final notes = await reopened.shortageNotesBetween('2026-12-17', '2026-12-17');
    expect(notes.map((n) => n.id), ['note-C1'],
        reason: 'the note he kept, and not the one he deleted');
    expect((await reopened.appSettings())['label.default'], 'الستيكر الصغير');

    // The shelf he sees after the relaunch is the shelf the saves produced.
    final shelfAfter = {
      for (final item in await reopened.allItems()) item.id: item.stockPacks
    };
    expect(shelfAfter, shelfBefore, reason: 'same shelf after the close');
    print('COMMIT sale=${soldBefore.plain} shelf=$shelfAfter '
        'movements=${await reopened.stockMovementCount()} '
        'notes=${notes.length} expenses=${expenses.length}');
  });
}
