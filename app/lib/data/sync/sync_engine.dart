import 'dart:convert';

import 'package:pharma_core/pharma_core.dart';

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
    final result =
        await client.enroll(code: code, deviceId: id, name: name);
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
    for (var start = 0; start < pending.length && start < max; start += batchSize) {
      final slice = pending.skip(start).take(batchSize).toList();
      final ops = <Map<String, dynamic>>[];
      final byId = <String, SyncOutboxEntry>{};
      for (final entry in slice) {
        final opId =
            '$device:${entry.entity.name}:${entry.entityId}:${entry.rev}';
        byId[opId] = entry;
        ops.add({
          'id': opId,
          'entity': entry.entity.name,
          'entityId': entry.entityId,
          'action': entry.action.name,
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

  /// The catalogue, once, and then only what changed: the phone remembers the
  /// version it holds and asks for what came after it.
  Future<int> pullCatalog() async {
    final auth = await token();
    if (auth == null || auth.isEmpty) throw StateError('not enrolled');
    final since = int.tryParse(await store.syncValue(catalogVersionKey) ?? '0') ?? 0;
    final result = await client.catalog(auth, since: since);
    for (final row in result.items) {
      final json = row['item'];
      if (json is! Map<String, dynamic>) continue;
      await store.upsertItem(Item.fromJson(json));
    }
    await store.setSyncValue(catalogVersionKey, '${result.version}');
    return result.count;
  }

  Future<Map<String, dynamic>> summary() async {
    final auth = await token();
    if (auth == null || auth.isEmpty) throw StateError('not enrolled');
    return client.summary(auth);
  }
}
