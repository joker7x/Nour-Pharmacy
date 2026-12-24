import 'dart:io';

import 'package:drift/native.dart';
import 'package:pharma_core/native.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharma_core/src/db/database.dart' show PharmacyDatabase;
import 'package:pharma_core/src/store/drift_store.dart';
import 'package:test/test.dart';

import 'fixtures.dart';
import 'sqlite_setup.dart';

/// A backup that cannot be restored is the same as no backup at all, and he
/// would only find that out on the day his phone dies. This takes a real
/// shop — sales, a supplier invoice, stock movements, a count, a shortage
/// note — backs it up the way the app does, restores that file into an empty
/// phone, and compares the two shops line by line and piastre by piastre.
/// The app opens `<documents>/pharmacy.sqlite`; the desktop tests open the
/// same file the same way, without the background isolate the phone uses.
PharmacyDatabase _openAt(String directory) =>
    PharmacyDatabase(NativeDatabase(File('$directory/pharmacy.sqlite')));

void main() {
  useSystemSqlite();

  late Directory phone;
  late PharmacyDatabase db;
  late DriftPharmacyStore store;

  setUp(() async {
    phone = Directory.systemTemp.createTempSync('restore-proof');
    db = _openAt(phone.path);
    store = DriftPharmacyStore(db);
    for (final item in shelf) {
      await store.upsertItem(item);
    }
    await store.upsertVendor(farmakan);
  });

  tearDown(() async {
    await db.close();
  });

  test('the backup restores into an empty phone, row for row', () async {
    final saveSale = SaveSale(store: store, clock: () => saleAt);
    final savePurchase = SavePurchase(store: store, clock: () => saleAt);

    final first = await saveSale(SaleRequest(
      ticketId: 'T1',
      shiftId: saleShiftId,
      cashierName: cashier,
      at: saleAt,
      lines: [
        SaleLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 2),
        SaleLineDraft(
            item: itemNamed('كتافلام 50 مجم'), packs: 1, discountBasisPoints: 1000),
        SaleLineDraft(item: itemNamed('فولتارين إيمولجيل'), packs: 1),
      ],
    ));
    expect(first.duplicate, isFalse);

    await saveSale(SaleRequest(
      ticketId: 'T2',
      shiftId: saleShiftId,
      cashierName: cashier,
      at: saleAt.add(const Duration(minutes: 20)),
      lines: [SaleLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 1)],
    ));

    await savePurchase(PurchaseRequest(
      vendor: farmakan,
      invoiceCode: 'INV-77',
      at: saleAt,
      lines: [
        PurchaseLineDraft(item: itemNamed('أوجمنتين 1 جم'), packs: 10),
        PurchaseLineDraft(item: itemNamed('كتافلام 50 مجم'), packs: 5),
      ],
    ));

    // A correction from a count, written the way the count screen writes it.
    await store.applyStockDeltas(
        [StockDelta(itemId: itemNamed('فولتارين إيمولجيل').id, packsDelta: -2, unitsDelta: 0)]);
    await store.recordStockMovements([
      StockMovement(
        id: 'count:1:3',
        itemId: itemNamed('فولتارين إيمولجيل').id,
        refType: 'adjust',
        refId: 'count:1',
        packsDelta: -2,
        unitsDelta: 0,
        at: saleAt.toIso8601String(),
        reason: 'جرد',
      ),
    ]);

    await store.insertShortageNoteIfAbsent(ShortageNote(
      id: 'note-1',
      date: '2026-12-24',
      time: '11:20',
      name: 'أوجمنتين 1 جم',
      quantity: 3,
      note: 'محتاج طلب',
    ));

    // What the shop holds before the phone is lost.
    final beforeTickets = await store.ticketsBetween('2000-01-01', '2030-01-01');
    final beforeTotal = beforeTickets.fold(
        Money.zero, (sum, ticket) => sum + ticket.grandTotal);
    final beforeLines = beforeTickets.fold<int>(
        0, (sum, ticket) => sum + ticket.lines.length);
    final beforeStock = {
      for (final item in await store.allItems()) item.id: item.stockPacks,
    };
    final beforeMovements = await store.stockMovementCount();
    final beforePurchases = await store.purchaseCount();
    print('BEFORE tickets=${beforeTickets.length} lines=$beforeLines '
        'total=${beforeTotal.plain} purchases=$beforePurchases '
        'movements=$beforeMovements');
    print('BEFORE shelf=${beforeStock.entries.map((e) => '${e.key}:${e.value}').join(',')}');

    // The backup the app takes, then a brand-new phone with nothing on it.
    final backupFile = '${phone.path}/backups/nour.db';
    await store.copyDatabaseTo(backupFile);
    expect(File(backupFile).existsSync(), isTrue);
    expect(File(backupFile).lengthSync(), greaterThan(0));
    print('BACKUP bytes=${File(backupFile).lengthSync()}');

    final fresh = Directory.systemTemp.createTempSync('restore-phone');
    File(backupFile).copySync('${fresh.path}/pharmacy.sqlite');
    final restored = _openAt(fresh.path);
    addTearDown(restored.close);
    final restoredStore = DriftPharmacyStore(restored);

    final afterTickets =
        await restoredStore.ticketsBetween('2000-01-01', '2030-01-01');
    final afterTotal = afterTickets.fold(
        Money.zero, (sum, ticket) => sum + ticket.grandTotal);
    final afterLines = afterTickets.fold<int>(
        0, (sum, ticket) => sum + ticket.lines.length);
    final afterStock = {
      for (final item in await restoredStore.allItems()) item.id: item.stockPacks,
    };

    print('AFTER  tickets=${afterTickets.length} lines=$afterLines '
        'total=${afterTotal.plain} purchases=${await restoredStore.purchaseCount()} '
        'movements=${await restoredStore.stockMovementCount()}');
    print('AFTER  shelf=${afterStock.entries.map((e) => '${e.key}:${e.value}').join(',')}');
    print('AFTER  ticket ids=${afterTickets.map((t) => '${t.id}/${t.grandTotal.plain}').join(',')}');
    expect(afterTickets.length, beforeTickets.length, reason: 'same tickets');
    expect(afterLines, beforeLines, reason: 'same lines');
    // Line for line: the same item, the same packs, the same money on each.
    String linesOf(List<PosTicket> tickets) => tickets
        .map((t) => t.lines
            .map((l) => '${l.name}|${l.packs}|${l.units}|'
                '${l.discountBasisPoints}|${l.lineTotal.plain}')
            .join(';'))
        .join('#');
    print('LINES  before=${linesOf(beforeTickets)}');
    print('LINES  after =${linesOf(afterTickets)}');
    expect(linesOf(afterTickets), linesOf(beforeTickets), reason: 'same lines, piastre for piastre');
    expect(afterTotal, beforeTotal, reason: 'same money, to the piastre');
    expect(afterStock, beforeStock, reason: 'same shelf');
    expect(await restoredStore.stockMovementCount(), beforeMovements,
        reason: 'same movement history');
    expect(await restoredStore.purchaseCount(), await store.purchaseCount(),
        reason: 'same supplier invoices');
    final notes = await restoredStore.shortageNotesBetween('2026-12-24', '2026-12-24');
    expect(notes.length, 1, reason: 'the shortage note came back');
    expect(notes.single.name, 'أوجمنتين 1 جم');
  });

  test('a damaged backup refuses to open instead of half-restoring', () async {
    await store.copyDatabaseTo('${phone.path}/backups/nour.db');
    final broken = Directory.systemTemp.createTempSync('restore-broken');
    final source = File('${phone.path}/backups/nour.db').readAsBytesSync();
    // The first 4 kB of a database: a real header and nothing usable after it.
    File('${broken.path}/pharmacy.sqlite')
        .writeAsBytesSync(source.sublist(0, 4096));

    Object? failure;
    try {
      final restored = _openAt(broken.path);
      final restoredStore = DriftPharmacyStore(restored);
      await restoredStore.ticketCount();
      await restored.close();
    } catch (error) {
      failure = error;
    }
    print('DAMAGED threw ${failure.runtimeType}: $failure');
    // Either it refuses outright or it opens and refuses on the first read:
    // both are a refusal, and neither leaves him with a shop that looks
    // restored and is not.
    expect(failure, isNotNull, reason: 'a truncated file must not open clean');
  });

  test('an older schema in the backup is upgraded, not rejected', () async {
    // The 0.5.3 file is a real older database; restoring it is the case where
    // the backup was taken by an older build and the app has moved on.
    final source = File('test/fixtures/from-053.sqlite');
    expect(source.existsSync(), isTrue, reason: 'the 0.5.3 fixture is here');
    final dir = Directory.systemTemp.createTempSync('restore-old');
    source.copySync('${dir.path}/pharmacy.sqlite');
    final restored = _openAt(dir.path);
    addTearDown(restored.close);
    final restoredStore = DriftPharmacyStore(restored);
    final items = await restoredStore.allItems();
    expect(items, isNotEmpty, reason: 'his rows survived the upgrade');
    final version = await restored
        .customSelect('PRAGMA user_version')
        .getSingle()
        .then((row) => row.data.values.first as int);
    print('OLD SCHEMA items=${items.length} user_version=$version '
        'codes=${items.map((i) => i.itemCode).join(',')}');
    expect(version, 12);
  });
}
