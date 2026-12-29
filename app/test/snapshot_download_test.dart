import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/sync/snapshot_download.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_engine.dart';

/// A client that answers the stream itself, so a line that drops mid-download
/// can be tested the way it happens.
class _Streaming extends http.BaseClient {
  _Streaming(this.onSend);
  final Future<http.StreamedResponse> Function(http.BaseRequest request) onSend;
  final List<Uri> seen = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    seen.add(request.url);
    return onSend(request);
  }
}

http.StreamedResponse _ok(String body) => http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      200,
      headers: {'content-type': 'application/x-ndjson'},
    );

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('snap'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<MemoryPharmacyStore> shop() async {
    final store = MemoryPharmacyStore();
    await store.setSyncValue(SyncEngine.tokenKey, 'secret-token');
    return store;
  }

  test('the whole shop lands in one file, and the part file is gone', () async {
    final store = await shop();
    final body = [
      '{"t":"meta","v":1,"counts":{"item":2,"vendor":0,"ticket":0,"purchase":0}}',
      '["item","1",1,{"id":1}]',
      '["item","2",1,{"id":2}]',
      '{"t":"done","entity":"item"}',
      '{"t":"done","entity":"vendor"}',
      '{"t":"done","entity":"ticket"}',
      '{"t":"done","entity":"purchase"}',
      '{"t":"end"}',
    ].join('\n');
    final client = SyncClient(
        baseUrl: 'https://example.invalid',
        client: _Streaming((_) async => _ok('$body\n')));

    final result = await SnapshotDownload(store, client).run(dir);

    expect(result.ok, isTrue, reason: result.error ?? '');
    expect(result.lines, 8);
    final file = File(result.path!);
    expect(file.existsSync(), isTrue);
    expect(File('${result.path}.part').existsSync(), isFalse);
    final lines = file.readAsLinesSync();
    expect(lines.first, contains('"t":"meta"'));
    expect(lines.last, '{"t":"end"}');
    expect(await store.syncValue(SnapshotDownload.partKey), '');
  });

  test('a dropped line keeps the file and the next press carries on from the '
      'last id, not from the beginning', () async {
    final store = await shop();
    var dropped = false;
    final seenHistory = <String>[];
    final client = SyncClient(
      baseUrl: 'https://example.invalid',
      client: _Streaming((request) async {
        if (request.url.path == '/v1/snapshot') {
          final controller = StreamController<List<int>>();
          controller.add(utf8.encode(
              '{"t":"meta","v":1,"counts":{"item":3}}\n["item","1",1,{}]\n["item","2",1,{}]\n'));
          // The line drops in the middle of the third record.
          controller.addError(const SocketException('gone'));
          unawaited(controller.close());
          return http.StreamedResponse(controller.stream, 200);
        }
        seenHistory.add(request.url.query);
        dropped = true;
        return http.StreamedResponse(
            Stream.value(utf8.encode(jsonEncode({
              'ok': true,
              'entity': 'item',
              'total': 3,
              'count': 1,
              'rows': [
                {'id': '3', 'rev': 1, 'payload': {'id': 3}}
              ],
            }))),
            200);
      }),
    );

    final first = await SnapshotDownload(store, client).run(dir);
    expect(first.ok, isFalse);
    expect(first.error, contains('النت قطع'));
    expect(first.error, isNot(contains('secret-token')),
        reason: 'the token never reaches a sentence he reads');
    final part = await store.syncValue(SnapshotDownload.partKey);
    expect(part, isNotEmpty);
    final partPath = part ?? "";
    expect(File(partPath).existsSync(), isTrue,
        reason: 'what was written is kept for the next press');

    // Second press: the stream is not asked again, the tail of the file says
    // where it stopped, and history brings the rest.
    final second = await SnapshotDownload(store, client).run(dir);
    expect(second.resumed, isTrue);
    expect(dropped, isTrue, reason: 'the rest came from /v1/history');
    expect(seenHistory.join(' '), contains('entity=item'));
    expect(seenHistory.join(' '), contains('after=2'));
    expect(second.ok, isTrue, reason: second.error ?? '');
  });
}
