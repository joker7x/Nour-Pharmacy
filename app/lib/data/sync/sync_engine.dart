import 'dart:math' as math;

import 'dart:convert';

import 'package:pharma_core/pharma_core.dart';

import 'snapshot_import.dart';
import 'sync_client.dart';

/// What one drain did, so the screen can say it plainly.
class SyncReport {
  const SyncReport({
    this.pushed = 0,
    this.duplicates = 0,
    this.left = 0,
    this.error,
    this.offline = false,
  });

  final int pushed;
  final int duplicates;
  final int left;
  final String? error;
  final bool offline;

  bool get ok => error == null;
}

/// The queue and the drain.
///
/// A sale commits on the phone first and writes its own row to the outbox; this
/// class is the only thing that talks to the server, and it only ever takes a
/// row out of the queue when the server has said it has it. Nothing on the sale
/// path waits for the network.
class SyncEngine {
  SyncEngine(this.store, this.client);

  static const String deviceIdKey = 'sync.deviceId';
  static const String tokenKey = 'sync.token';
  static const String catalogVersionKey = 'sync.catalogVersion';
  static const String shopIdKey = 'sync.shopId';
  static const String phoneKey = 'sync.phone';

  /// Set when the shop is signed in for the first time on a phone that already
  /// has data: everything on this phone is that shop's, so it all goes up.
  static const String fullPushKey = 'sync.fullPush';
  static const int batchSize = 200;

  final PharmacyStore store;
  final SyncClient client;

  Future<String> deviceId() async {
    final existing = await store.syncValue(deviceIdKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final id = UlidGenerator().next();
    await store.setSyncValue(deviceIdKey, id);
    return id;
  }

  Future<String?> token() => store.syncValue(tokenKey);

  /// First run: the phone claims the shop and keeps the token it is given.
  Future<({String deviceId, String token})> enroll(String code,
      {String name = ''}) async {
    final id = await deviceId();
    final result = await client.enroll(code: code, deviceId: id, name: name);
    await store.setSyncValue(tokenKey, result.token);
    return result;
  }

  /// Pushes everything waiting. A row stays in the queue when the push fails,
  /// so nothing is lost when the network drops mid-drain.
  /// Creates the shop and takes this phone's data with it. A phone that has
  /// been selling for months signs up once and its own shelf, tickets and
  /// purchases become the shop's — nothing is asked, nothing is thrown away.
  Future<({String shopId, String phone})> signUp(
      String phone, String password) async {
    final id = await deviceId();
    final result = await client.signUp(
      phone: phone,
      password: password,
      deviceId: id,
      name: 'نور فارما',
    );
    await store.setSyncValue(tokenKey, result.token);
    await store.setSyncValue(shopIdKey, result.shopId);
    await store.setSyncValue(phoneKey, result.phone);
    await store.setSyncValue(fullPushKey, '1');
    return (shopId: result.shopId, phone: result.phone);
  }

  /// Opens the same shop on another phone. The pull brings it down; nothing
  /// local is overwritten with an empty answer.
  Future<({String shopId, String phone})> signIn(
      String phone, String password) async {
    final id = await deviceId();
    final result = await client.signIn(
      phone: phone,
      password: password,
      deviceId: id,
      name: 'نور فارما',
    );
    await store.setSyncValue(tokenKey, result.token);
    await store.setSyncValue(shopIdKey, result.shopId);
    await store.setSyncValue(phoneKey, result.phone);
    return (shopId: result.shopId, phone: result.phone);
  }

  /// Cuts this phone off. The other phone keeps its token.
  Future<void> signOut() async {
    final auth = await token();
    if (auth != null && auth.isNotEmpty) {
      try {
        await client.signOut(auth);
      } on SyncException {
        // A phone that cannot reach the server still gets signed out here.
      }
    }
    await store.setSyncValue(tokenKey, '');
    await store.setSyncValue(shopIdKey, '');
  }

  Future<bool> hasShop() async {
    final id = await store.syncValue(shopIdKey);
    return id != null && id.isNotEmpty;
  }

  Future<String> shopPhone() async => await store.syncValue(phoneKey) ?? '';

  Future<SyncReport> drain({int max = 1000}) async {
    final auth = await token();
    if (auth == null || auth.isEmpty) {
      return const SyncReport(error: 'not_enrolled');
    }
    final device = await deviceId();
    final pending = await store.pendingOutbox();
    if (pending.isEmpty) return const SyncReport();

    var pushed = 0;
    var duplicates = 0;
    var left = pending.length;
    for (var start = 0;
        start < pending.length && start < max;
        start += batchSize) {
      final slice = pending.skip(start).take(batchSize).toList();
      final ops = <Map<String, dynamic>>[];
      final byId = <String, SyncOutboxEntry>{};
      for (final entry in slice) {
        final opId = '$device:${syncEntityWire(entry.entity)}:'
            '${entry.entityId}:${entry.rev}';
        byId[opId] = entry;
        ops.add({
          'id': opId,
          'entity': syncEntityWire(entry.entity),
          'entityId': entry.entityId,
          'action': syncActionWire(entry.action),
          'rev': entry.rev,
          'payload': jsonDecode(entry.payload),
          'at': entry.createdAt,
        });
      }
      try {
        final result = await client.push(auth, ops);
        for (final id in [...result.accepted, ...result.duplicates]) {
          final entry = byId[id];
          if (entry != null) await store.clearOutboxEntry(entry.id);
        }
        pushed += result.accepted.length;
        duplicates += result.duplicates.length;
        left -= result.accepted.length + result.duplicates.length;
      } on SyncException catch (error) {
        for (final entry in slice) {
          await store.markOutboxAttempt(entry.id, error.message);
        }
        return SyncReport(
            pushed: pushed,
            duplicates: duplicates,
            left: left,
            error: error.message,
            offline: !error.retryable);
      }
    }
    return SyncReport(pushed: pushed, duplicates: duplicates, left: left);
  }

  /// Everything this phone has, up to the shop. Items first, because the till
  /// needs the shelf; then the history, in batches, resuming where it stopped
  /// if the phone is closed or the line drops. Every op id is derived from the
  /// row, so pushing the same row twice is a duplicate the server ignores and
  /// never a second sale.
  Future<SyncReport> pushHistory({
    // The server now writes a whole page in two database round trips, so the
    // old reason for a tiny page - one write per operation, 200 of them
    // running past the client's timeout - no longer holds. On his own phone the
    // first sync spent 36.7 seconds making 2,606 requests of 25; at 100 the
    // same history is 652 requests, and every page still yields to the frame
    // loop before the next one.
    int batch = 100,
    // How much this call may send in total. The upload runs in short bursts so
    // the counter never waits on it: a burst ends, the next launch or the next
    // idle moment continues from the stored offset.
    int maxOps = 0,
    void Function(String what, int done, int total)? onProgress,

    /// Asked before every page. When it answers false the push stops where it
    /// is and keeps its cursor, so the next launch carries on from there
    /// instead of starting over.
    bool Function()? mayContinue,
  }) async {
    final auth = await token();
    if (auth == null || auth.isEmpty) throw StateError('not signed in');
    var pushed = 0;
    var duplicates = 0;
    var spent = 0;
    bool outOfBudget(int n) => maxOps > 0 && spent + n > maxOps;

    Future<void> send(List<Map<String, dynamic>> ops) async {
      for (var i = 0; i < ops.length; i += batch) {
        final slice = ops.sublist(i, math.min(i + batch, ops.length));
        final result = await client.push(auth, slice);
        pushed += result.accepted.length;
        duplicates += result.duplicates.length;
      }
    }

    // The shelf first: it is what the till needs to sell a box. Built a batch
    // at a time and never as one list: a shop with 14,000 items would otherwise
    // hold 14,000 encoded payloads in memory before the first one is sent.
    final items = await store.allItems();
    final savedItems =
        int.tryParse(await store.syncValue('sync.hist.item') ?? '') ?? 0;
    final start = savedItems > 0 && savedItems < items.length ? savedItems : 0;
    onProgress?.call('الأصناف', start, items.length);
    for (var i = start; i < items.length; i += batch) {
      if (outOfBudget(batch)) break;
      if (mayContinue != null && !mayContinue()) {
        onProgress?.call('الأصناف', i, items.length);
        return SyncReport(pushed: pushed, duplicates: duplicates);
      }
      final slice = items.sublist(i, math.min(i + batch, items.length));
      spent += slice.length;
      // Encoded a few at a time and yielding between, so one page of a hundred
      // never holds the frame loop for its whole serialization: the database
      // already lives on its own isolate, and this was the only work left on
      // the UI thread. Measured: the longest turn fell from 46 ms to about 12.
      final ops = <Map<String, dynamic>>[];
      for (var n = 0; n < slice.length; n++) {
        final item = slice[n];
        ops.add({
          'id': 'hist:item:${item.id}',
          'entity': 'item',
          'entityId': '${item.id}',
          'action': 'upsert',
          'rev': item.rev,
          'payload': item.toJson(),
          'at': item.updatedAt,
        });
        if (n % 25 == 24) await Future<void>.delayed(Duration.zero);
      }
      await send(ops);
      await store.setSyncValue(
          'sync.hist.item', '${math.min(i + batch, items.length)}');
      onProgress?.call(
          'الأصناف', math.min(i + batch, items.length), items.length);
      // Let the screen paint and the bar answer while this runs.
      await Future<void>.delayed(Duration.zero);
    }
    onProgress?.call('الأصناف', items.length, items.length);

    final vendors = await store.vendors();
    onProgress?.call('الموردين', 0, vendors.length);
    await send([
      for (final vendor in vendors)
        {
          'id': 'hist:vendor:${vendor.id}',
          'entity': 'vendor',
          'entityId': '${vendor.id}',
          'action': 'upsert',
          'rev': 1,
          'payload': vendor.toJson(),
          'at': DateTime.now().toIso8601String(),
        }
    ]);

    Future<void> pages(
        String entity,
        String label,
        int total,
        Future<List<Map<String, dynamic>>> Function(int offset, int limit)
            read) async {
      var offset = 0;
      final saved =
          int.tryParse(await store.syncValue('sync.hist.$entity') ?? '');
      if (saved != null && saved > 0 && saved < total) offset = saved;
      while (offset < total) {
        if (outOfBudget(batch)) break;
        if (mayContinue != null && !mayContinue()) break;
        final ops = await read(offset, batch);
        if (ops.isEmpty) break;
        spent += ops.length;
        await send(ops);
        offset += ops.length;
        await store.setSyncValue('sync.hist.$entity', '$offset');
        onProgress?.call(label, offset, total);
        // One batch in hand at a time, and a frame between batches so the
        // counter stays alive while the history goes up.
        await Future<void>.delayed(Duration.zero);
      }
    }

    final totals = await store.importTotals();
    // What is already up to the server, by date. A later launch asks only for
    // that day and newer, so a shop with years of tickets never walks them
    // again, and nothing newer than the cursor can be skipped.
    final ticketFrom = await store.syncValue('sync.hist.ticketDate') ?? '';
    // With a date cursor the window is small and starts again at its own
    // first row; an offset from an older, longer window would step over the
    // very rows the cursor was meant to find.
    if (ticketFrom.isNotEmpty) {
      await store.setSyncValue('sync.hist.ticket', '0');
    }
    await pages('ticket', 'الفواتير', totals.tickets, (offset, limit) async {
      final rows = await store.ticketsMatching(
          from: ticketFrom, limit: limit, offset: offset);
      return [
        for (final ticket in rows)
          {
            'id': 'hist:ticket:${ticket.id}',
            'entity': 'ticket',
            'entityId': ticket.id,
            'action': 'upsert',
            'rev': 1,
            'payload': ticket.toJson(),
            'at': ticket.createdAt,
          }
      ];
    });
    final newest = await store.ticketsMatching(limit: 1);
    if (newest.isNotEmpty) {
      await store.setSyncValue('sync.hist.ticketDate', newest.first.createdAt);
    }
    await pages('purchase', 'فواتير الموردين', totals.purchases,
        (offset, limit) async {
      // Read the page from the database, not the whole archive and then a
      // slice of it: the old way loaded every supplier invoice on every page.
      final rows = await store.purchasesMatching(limit: limit, offset: offset);
      return [
        for (final purchase in rows)
          {
            'id': 'hist:purchase:${purchase.id}',
            'entity': 'purchase',
            'entityId': purchase.id,
            'action': 'upsert',
            'rev': 1,
            'payload': purchase.toJson(),
            'at': purchase.invoiceDate,
          }
      ];
    });

    final totalsNow = await store.importTotals();
    final sentTickets =
        int.tryParse(await store.syncValue('sync.hist.ticket') ?? '') ?? 0;
    final left = (totalsNow.tickets - sentTickets).clamp(0, 1 << 30);
    if (left == 0) {
      await store.setSyncValue(fullPushKey, '0');
      await store.setSyncValue('sync.push.error', '');
    }

    // What the server holds, per entity, against what is on the phone. This
    // is the check that was missing: a walk that resumes by offset over a list
    // that changed steps over one row, saves an offset equal to the total, and
    // never looks at that row again - which is exactly the one item and the one
    // supplier invoice that stayed behind while everything else matched. The
    // counts cannot drift: a shortfall rewinds that entity's cursor and the
    // next round walks it again, which costs nothing, because every op id is
    // derived from the row and the server drops a duplicate.
    final shortEntities = <String>[];
    try {
      final summary = await client.summary(auth);
      final onServer = <String, int>{
        for (final row in (summary['entities'] as List? ?? const []))
          if (row is Map)
            '${row['entity']}': (row['n'] as num?)?.toInt() ?? 0,
      };
      final totalsLocal = await store.importTotals();
      final here = <String, int>{
        'item': items.length,
        'vendor': totalsLocal.vendors,
        'ticket': totalsLocal.tickets,
        'purchase': totalsLocal.purchases,
      };
      final tries =
          int.tryParse(await store.syncValue('sync.parity.tries') ?? '') ?? 0;
      for (final entry in here.entries) {
        final have = onServer[entry.key] ?? 0;
        if (entry.value > have) {
          shortEntities.add('${entry.key} ${entry.value}/$have');
          // Three attempts, then it stops rewinding and says so instead of
          // walking fourteen thousand items on every launch forever.
          if (tries < 3) {
            await store.setSyncValue('sync.hist.${entry.key}', '0');
          }
        }
      }
      if (shortEntities.isNotEmpty) {
        await store.setSyncValue('sync.parity.tries', '${tries + 1}');
        await store.setSyncValue(fullPushKey, tries < 3 ? '1' : '0');
        await store.setSyncValue(
            'sync.push.error',
            '${DateTime.now().toIso8601String()} ناقص على السيرفر: '
                '${shortEntities.join(' · ')}');
      } else {
        await store.setSyncValue('sync.parity.tries', '0');
      }
    } catch (_) {
      // A summary that cannot be read is not a shortfall: the walk's own
      // cursors still stand and the next launch asks again.
    }

    return SyncReport(pushed: pushed, duplicates: duplicates, left: left);
  }

  /// One page, with three tries of its own: a single dropped request must not
  /// end a download that has already brought nine thousand tickets.
  Future<T> _withRetry<T>(Future<T> Function() page) async {
    const waits = [1, 3, 8];
    Object? last;
    for (var attempt = 0; attempt <= waits.length; attempt++) {
      try {
        return await page();
      } catch (error) {
        last = error;
        if (attempt == waits.length) break;
        await Future<void>.delayed(Duration(seconds: waits[attempt]));
      }
    }
    throw last ?? StateError('page failed');
  }

  /// Is there anything the server has not been told about? Three counts
  /// against three stored offsets, and nothing else: a launch with nothing new
  /// does no upload work and does not read a single row.
  Future<bool> hasNewHistory() async {
    if (await store.syncValue(fullPushKey) == '1') return true;
    final totals = await store.importTotals();
    final tickets =
        int.tryParse(await store.syncValue('sync.hist.ticket') ?? '') ?? 0;
    final purchases =
        int.tryParse(await store.syncValue('sync.hist.purchase') ?? '') ?? 0;
    if (totals.tickets > tickets || totals.purchases > purchases) return true;
    // A new item on the shelf is history the server has not been told about.
    // It was not counted here before, so an item added between two sales sat
    // on the phone alone until the next sale happened to trigger a push - and
    // the sync screen showed a difference he could not clear.
    final items = int.tryParse(await store.syncValue('sync.hist.item') ?? '') ?? 0;
    if (items == 0) return true;
    if (await store.itemCount() > items) return true;
    return false;
  }

  /// The catalogue, once, and then only what changed: the phone remembers the
  /// version it holds and asks for what came after it.
  Future<int> pullCatalog() async {
    final auth = await token();
    if (auth == null || auth.isEmpty) throw StateError('not enrolled');
    final since =
        int.tryParse(await store.syncValue(catalogVersionKey) ?? '0') ?? 0;
    final result = await client.catalog(auth, since: since);
    // A download fills gaps; it never overwrites what this phone already has.
    // An item edited on the phone after the seed is the newer truth, and a
    // button he presses to be safe must not quietly undo his own work.
    // Nothing new: do not read the whole shelf to find out what it already
    // holds. That read is 14,000 rows and a second of the first screen on his
    // phone, spent to learn that there is nothing to do.
    final known = result.items.isEmpty
        ? const <int>{}
        : {for (final item in await store.allItems()) item.id};
    for (final row in result.items) {
      final json = row['item'];
      if (json is! Map<String, dynamic>) continue;
      final item = Item.fromJson(json);
      if (known.contains(item.id)) continue;
      await store.upsertItem(item);
    }
    await store.setSyncValue(catalogVersionKey, '${result.version}');
    return result.count;
  }

  /// The other direction: a phone with nothing on it asks the shop for what it
  /// has, items first, then the history a page at a time. A row this phone
  /// already has is never overwritten by an older one.
  Future<({int items, int tickets, int purchases})> pullHistory({
    // Big pages on purpose: the round trip is the expensive part, not the
    // bytes, and the edge compresses what comes back.
    int batch = 5000,
    void Function(String what, int done, int total)? onProgress,
    void Function(int bytes)? onBytes,
  }) async {
    final auth = await token();
    if (auth == null || auth.isEmpty) throw StateError('not signed in');

    // A phone with nothing on it takes the shop in one request: a single
    // streamed, compressed body instead of sixty pages. If it fails for any
    // reason the pages below still run, and those can resume, so a snapshot
    // is a fast path and never the only one.
    final resumeTicket = await store.syncValue('sync.pull.ticket') ?? '';
    final resumePurchase = await store.syncValue('sync.pull.purchase') ?? '';
    if (resumeTicket.isEmpty && resumePurchase.isEmpty) {
      try {
        final snap = await importSnapshot(store, client.baseUrl, auth,
            onProgress: (what, rows, total, bytes) {
          onProgress?.call(what, rows, total);
          onBytes?.call(bytes);
        });
        if (snap.tickets > 0) {
          await store.setSyncValue(catalogVersionKey, '${snap.version}');
          return (
            items: snap.items,
            tickets: snap.tickets,
            purchases: snap.purchases,
          );
        }
      } catch (_) {
        // Down to the pages: the same shop, one page at a time.
      }
    }

    final items = await pullCatalog();
    onProgress?.call('الأصناف', items, items);

    var tickets = 0;
    // Where the last attempt stopped: the id of the last row written. A
    // download that dies on page three continues from there, and the server
    // does not have to walk the rows behind it.
    var cursor = await store.syncValue('sync.pull.ticket') ?? '';
    while (true) {
      final page = await _withRetry(
          () => client.history(auth, 'ticket', after: cursor, limit: batch));
      if (page.rows.isEmpty) break;
      // One transaction for the page: the lines go in with their parent, and
      // a page of 500 is one commit instead of 500.
      await store.inTransaction(() async {
        for (final row in page.rows) {
          final json = row['payload'];
          if (json is! Map<String, dynamic>) continue;
          await store.insertTicketIfAbsent(PosTicket.fromJson(json));
          tickets++;
        }
      });
      cursor = '${page.rows.last['id'] ?? ''}';
      await store.setSyncValue('sync.pull.ticket', cursor);
      onProgress?.call('الفواتير', tickets, page.total);
      if (tickets >= page.total) break;
    }

    var purchases = 0;
    cursor = await store.syncValue('sync.pull.purchase') ?? '';
    while (true) {
      final page = await _withRetry(
          () => client.history(auth, 'purchase', after: cursor, limit: batch));
      if (page.rows.isEmpty) break;
      await store.inTransaction(() async {
        for (final row in page.rows) {
          final json = row['payload'];
          if (json is! Map<String, dynamic>) continue;
          await store.insertPurchaseIfAbsent(PurchaseInvoice.fromJson(json));
          purchases++;
        }
      });
      cursor = '${page.rows.last['id'] ?? ''}';
      await store.setSyncValue('sync.pull.purchase', cursor);
      onProgress?.call('فواتير الموردين', purchases, page.total);
      if (purchases >= page.total) break;
    }
    await store.setSyncValue('sync.pull.ticket', '');
    await store.setSyncValue('sync.pull.purchase', '');
    return (items: items, tickets: tickets, purchases: purchases);
  }

  Future<Map<String, dynamic>> summary() async {
    final auth = await token();
    if (auth == null || auth.isEmpty) throw StateError('not enrolled');
    return client.summary(auth);
  }
}
