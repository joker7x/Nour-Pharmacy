import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/launch_record.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_engine.dart';

/// The launch record leaves the phone or leaves its reason behind. Nothing here
/// needs a device: a fake server stands in for the worker.
void main() {
  Future<MemoryPharmacyStore> enrolled() async {
    final store = MemoryPharmacyStore();
    await store.setSyncValue(SyncEngine.tokenKey, 'tok-123');
    return store;
  }

  test('a record that lands is sent once and then cleared', () async {
    final store = await enrolled();
    await store.setAppSetting('diag.pending', jsonEncode({'open': 452}));
    var calls = 0;
    String? path;
    Map<String, dynamic>? body;
    final client = SyncClient(
      baseUrl: 'https://example.invalid',
      client: MockClient((request) async {
        calls++;
        path = request.url.path;
        body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(request.headers['authorization'], 'Bearer tok-123');
        return http.Response('{"ok":true}', 200);
      }),
    );

    final outcome = await sendLaunchRecord(store, client: client);

    expect(outcome, 'ok');
    expect(calls, 1);
    expect(path, '/v1/diag');
    expect(body!['open'], 452);
    final settings = await store.appSettings();
    expect(settings['diag.pending'], '');
    expect(settings['diag.last_send'], startsWith('ok '));

    // A second launch with nothing pending sends nothing at all.
    final again = await sendLaunchRecord(store, client: client);
    expect(again, 'empty');
    expect(calls, 1);
  });

  test('a refused record keeps the record and writes the reason', () async {
    final store = await enrolled();
    await store.setAppSetting('diag.pending', jsonEncode({'open': 9}));
    final client = SyncClient(
      baseUrl: 'https://example.invalid',
      client: MockClient((request) async =>
          http.Response('{"ok":false,"error":"unauthorized"}', 401)),
    );

    final outcome = await sendLaunchRecord(store, client: client);

    expect(outcome, contains('http 401'));
    final settings = await store.appSettings();
    expect(settings['diag.pending'], isNotEmpty,
        reason: 'the record has to survive to be sent by the next launch');
    expect(settings['diag.last_send'], contains('http 401'));
  });

  test('a phone with no token sends nothing and keeps the record', () async {
    final store = MemoryPharmacyStore();
    await store.setAppSetting('diag.pending', jsonEncode({'open': 1}));
    var calls = 0;
    final client = SyncClient(
      baseUrl: 'https://example.invalid',
      client: MockClient((request) async {
        calls++;
        return http.Response('{}', 200);
      }),
    );

    expect(await sendLaunchRecord(store, client: client), 'no-token');
    expect(calls, 0);
    expect((await store.appSettings())['diag.pending'], isNotEmpty);
  });
}
