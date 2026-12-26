import 'dart:convert';
import 'dart:io';

import 'package:pharma_core/pharma_core.dart';

export 'snapshot_import_stub.dart' show SnapshotProgress;
import 'snapshot_import_stub.dart' show SnapshotProgress;

/// The whole shop in one request, written as it arrives.
///
/// The server streams newline-delimited JSON, gzipped: one line per record,
/// items first, then vendors, tickets and supplier invoices. Nothing is held
/// in memory as a whole document - a line is parsed, written, and let go - so
/// 49,000 tickets cost the phone no more than one page did.
Future<({int items, int vendors, int tickets, int purchases, int version})>
    importSnapshot(
  PharmacyStore store,
  String baseUrl,
  String token, {
  SnapshotProgress? onProgress,
}) async {
  // The body is unzipped here, on the way in, rather than trusted to the
  // client's own handling: an explicit decoder works whether or not the
  // socket layer decided to decompress, and a wrong guess costs the whole
  // download.
  final client = HttpClient()
    ..autoUncompress = false
    ..connectionTimeout = const Duration(seconds: 30);
  var items = 0;
  var vendors = 0;
  var tickets = 0;
  var purchases = 0;
  var bytes = 0;
  var total = 0;
  var version = 0;
  final totals = <String, int>{};

  // What is waiting to be written, per entity, and the count the server gave
  // for it. Batches go in one transaction each, so a big page is one commit.
  const batch = 2000;
  final pending = <String, List<Map<String, dynamic>>>{};

  Future<void> flush(String entity) async {
    final rows = pending.remove(entity) ?? const <Map<String, dynamic>>[];
    if (rows.isEmpty) return;
    await store.inTransaction(() async {
      switch (entity) {
        case 'item':
          await store.insertItems([for (final r in rows) Item.fromJson(r)]);
        case 'vendor':
          await store.insertVendors([
            for (final r in rows)
              Vendor(
                id: (r['id'] as num).toInt(),
                name: '${r['name'] ?? ''}',
                shortname: '${r['shortname'] ?? ''}',
                telephone: '${r['telephone'] ?? ''}',
                type: '${r['type'] ?? 'supplier'}',
                address: r['address'] as String?,
                tradeDiscountBasisPoints:
                    (((r['tradeDiscount'] as num?) ?? 0) * 100).round(),
                extraDiscountBasisPoints:
                    (((r['extraDiscount'] as num?) ?? 0) * 100).round(),
                notes: r['notes'] as String?,
                active: (r['active'] as bool?) ?? true,
              ),
          ]);
        case 'ticket':
          for (final r in rows) {
            await store.insertTicketIfAbsent(PosTicket.fromJson(r));
          }
        case 'purchase':
          for (final r in rows) {
            await store.insertPurchaseIfAbsent(PurchaseInvoice.fromJson(r));
          }
      }
    });
    if (entity == 'item') items += rows.length;
    if (entity == 'vendor') vendors += rows.length;
    if (entity == 'ticket') tickets += rows.length;
    if (entity == 'purchase') purchases += rows.length;
    onProgress?.call(
      switch (entity) {
        'item' => 'الأصناف',
        'vendor' => 'الموردين',
        'ticket' => 'الفواتير',
        _ => 'فواتير الموردين',
      },
      switch (entity) {
        'item' => items,
        'vendor' => vendors,
        'ticket' => tickets,
        _ => purchases,
      },
      totals[entity] ?? 0,
      bytes,
    );
  }

  try {
    final request = await client.getUrl(Uri.parse('$baseUrl/v1/snapshot'));
    request.headers.set('authorization', 'Bearer $token');
    request.headers.set('accept-encoding', 'gzip');
    final response = await request.close();
    if (response.statusCode != 200) {
      throw HttpException('snapshot ${response.statusCode}');
    }

    // Bytes, not a string: a multi-byte Arabic name can be split across two
    // chunks, so a line is only decoded once its newline has arrived.
    var carry = <int>[];
    final Stream<List<int>> body =
        response.headers.value('content-encoding') == 'gzip'
            ? gzip.decoder.bind(response)
            : response;
    await for (final chunk in body) {
      bytes += chunk.length;
      var start = 0;
      for (var i = 0; i < chunk.length; i++) {
        if (chunk[i] != 10) continue;
        carry.addAll(chunk.sublist(start, i));
        start = i + 1;
        final line = utf8.decode(carry, allowMalformed: true);
        carry = <int>[];
        if (line.isEmpty) continue;
        final Object? parsed;
        try {
          parsed = jsonDecode(line);
        } catch (_) {
          continue;
        }
        if (parsed is Map) {
          final type = parsed['t'];
          if (type == 'meta') {
            final counts = parsed['counts'];
            if (counts is Map) {
              for (final entry in counts.entries) {
                totals['${entry.key}'] = (entry.value as num).toInt();
              }
              total = totals.values.fold(0, (a, b) => a + b);
            }
            version = ((parsed['catalogVersion'] as num?) ?? 0).toInt();
          }
          continue;
        }
        if (parsed is! List || parsed.length < 4) continue;
        final entity = '${parsed[0]}';
        final payload = parsed[3];
        if (payload is! Map<String, dynamic>) continue;
        final list = pending.putIfAbsent(entity, () => []);
        list.add(payload);
        if (list.length >= batch) await flush(entity);
      }
      carry.addAll(chunk.sublist(start));
    }
    for (final entity in pending.keys.toList()) {
      await flush(entity);
    }
  } finally {
    client.close(force: true);
  }

  onProgress?.call('تم', items + vendors + tickets + purchases, total, bytes);
  return (
    items: items,
    vendors: vendors,
    tickets: tickets,
    purchases: purchases,
    version: version,
  );
}
