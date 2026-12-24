import 'dart:io';

import 'package:drift/native.dart';
import 'package:pharma_core/native.dart';
import 'package:test/test.dart';

import 'sqlite_setup.dart';

/// What the first screen waits on, at the size of his real shop: 14,183 items,
/// 49,250 sales tickets and the movements behind them. The numbers are printed
/// so a change can be judged against them instead of by feel.
void main() {
  useSystemSqlite();

  test('the cost of opening and of the first screen, at his size', () async {
    final file = File('/tmp/startup-bench.sqlite');
    if (file.existsSync()) file.deleteSync();

    final openWatch = Stopwatch()..start();
    final db = PharmacyDatabase(NativeDatabase(file));
    final store = DriftPharmacyStore(db);
    await store.appSettings();
    openWatch.stop();

    final fill = Stopwatch()..start();
    await db.transaction(() async {
      for (var i = 1; i <= 14183; i++) {
        await db.customStatement(
          'INSERT OR REPLACE INTO items (id, item_code, name, parts, '
          'sales_price, cost_price, stock_packs, stock_units, min_stock_alert, '
          'expiry_date, barcodes) VALUES (?,?,?,?,?,?,?,?,?,?,?)',
          [
            i,
            '1${i.toString().padLeft(5, '0')}',
            'صنف رقم $i',
            10,
            8750,
            6200,
            i % 40,
            0,
            10,
            '2027-09-30',
            '[]',
          ],
        );
      }
      for (var i = 1; i <= 49250; i++) {
        final year = 2024 + (i % 3);
        final iso = '$year-${(1 + i % 12).toString().padLeft(2, '0')}-'
            '${(1 + i % 28).toString().padLeft(2, '0')}';
        await db.customStatement(
          'INSERT OR REPLACE INTO pos_tickets (id, ticket_number, date, '
          'date_iso, time, type, cashier, shift_id, lines, subtotal, '
          'discount, grand_total, paid_amount, change_amount, payment_method, '
          'status) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)',
          [
            't$i',
            '$i',
            iso,
            iso,
            '11:20',
            'cash',
            'د/محمد وجيه',
            1,
            '[{"itemId":${1 + i % 14183}}]',
            8750,
            0,
            8750,
            8750,
            0,
            'cash',
            'completed',
          ],
        );
        await db.customStatement(
          'INSERT OR REPLACE INTO stock_movements (id, item_id, ref_type, '
          'ref_id, packs_delta, units_delta, at, reason) '
          'VALUES (?,?,?,?,?,?,?,?)',
          ['m$i', 1 + i % 14183, 'sale', 't$i', -1, 0, iso, 'بيع'],
        );
      }
    });
    fill.stop();

    final itemsWatch = Stopwatch()..start();
    final items = await store.allItems();
    itemsWatch.stop();

    final movedWatch = Stopwatch()..start();
    final moved = await store.movedItemIds();
    movedWatch.stop();

    final todayWatch = Stopwatch()..start();
    final today = await store.ticketsForDate('2026-12-18');
    todayWatch.stop();

    // The three counts the home screen needs instead of the rows above.
    final countWatch = Stopwatch()..start();
    final inStock = await store.itemsInStockCount();
    final short = await store.shortageCount();
    final expiring = await store.expiringCount();
    countWatch.stop();

    // ignore: avoid_print
    print('STARTUP open=${openWatch.elapsedMilliseconds}ms '
        'fill=${fill.elapsedMilliseconds}ms '
        'allItems=${itemsWatch.elapsedMilliseconds}ms (${items.length} items) '
        'movedItemIds=${movedWatch.elapsedMilliseconds}ms (${moved.length} ids) '
        'ticketsForDate=${todayWatch.elapsedMilliseconds}ms (${today.length}) '
        'homeCounts=${countWatch.elapsedMilliseconds}ms '
        '($inStock in stock, $short short, $expiring expiring)');

    expect(items, isNotEmpty);
    await db.close();
  }, timeout: const Timeout(Duration(minutes: 4)));
}
