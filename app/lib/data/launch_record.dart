import 'dart:convert';

import 'package:pharma_core/pharma_core.dart';

import 'error_text.dart';
import 'sync/sync_client.dart';
import 'sync/sync_engine.dart';

/// Sends the launch record the phone keeps in `diag.pending`, and writes what
/// happened into `diag.last_send`.
///
/// Kept out of the screen so it can be tested without a phone: a record that
/// never lands has to leave its reason behind, and a record that lands has to
/// clear itself, or the next launch sends the same stale numbers forever.
///
/// Returns the outcome as it was written down: `ok`, `no-token`, `empty`,
/// `bad-record`, or the reason the request failed.
Future<String> sendLaunchRecord(
  PharmacyStore store, {
  SyncClient? client,
}) async {
  final engine = SyncEngine(store, client ?? SyncClient());
  final token = await engine.token();
  if (token == null || token.isEmpty) return 'no-token';
  final pending = (await store.appSettings())['diag.pending'] ?? '';
  if (pending.isEmpty) return 'empty';
  Object? body;
  try {
    body = jsonDecode(pending);
  } catch (_) {
    body = null;
  }
  if (body is! Map<String, dynamic>) {
    await store.setAppSetting(
        'diag.last_send', '${DateTime.now().toIso8601String()} bad-record');
    return 'bad-record';
  }
  try {
    await engine.client.sendDiag(token, body);
    await store.setAppSetting('diag.pending', '');
    await store.setAppSetting(
        'diag.last_send', 'ok ${DateTime.now().toIso8601String()}');
    return 'ok';
  } catch (error) {
    // The screen says a sentence; this record says the status too, because
    // "the server refused it" and "the phone could not reach the server" are
    // different faults and only one of them is worth another build.
    final text = error is SyncException
        ? 'http ${error.status} - ${plainError(error)}'
        : plainError(error);
    await store.setAppSetting(
        'diag.last_send', '${DateTime.now().toIso8601String()} $text');
    return text;
  }
}
