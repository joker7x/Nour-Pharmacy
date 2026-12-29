import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:pharma_core/pharma_core.dart';

import 'sync_client.dart';
import 'sync_engine.dart';

/// What came of one press on «نزّل نسخة من السيرفر».
class SnapshotResult {
  const SnapshotResult(
      {this.path, this.lines = 0, this.bytes = 0, this.error, this.resumed = false});

  /// The finished file, ready for the share sheet. Null when it did not finish.
  final String? path;
  final int lines;
  final int bytes;
  final String? error;

  /// True when this run carried on from a page an earlier run had reached.
  final bool resumed;

  bool get ok => path != null;
}

/// A copy of everything the server holds for this shop, written to a file on
/// the phone.
///
/// The download is the server's own stream: the bytes go to the file as they
/// arrive, so fifty thousand tickets never sit in memory and no JSON is built
/// on the thread that paints. A run that the line cuts short keeps its file and
/// remembers which entity and which id it reached; the next press carries on
/// from there instead of starting the whole shop again.
class SnapshotDownload {
  SnapshotDownload(this.store, this.client);

  final PharmacyStore store;
  final SyncClient client;

  static const List<String> entities = ['item', 'vendor', 'ticket', 'purchase'];
  static const String partKey = 'snapshot.part';
  static String afterKey(String entity) => 'snapshot.after.$entity';
  static String doneKey(String entity) => 'snapshot.done.$entity';

  Future<SnapshotResult> run(
    Directory dir, {
    void Function(int lines, int bytes)? onProgress,
    bool Function()? mayContinue,
  }) async {
    final token = await store.syncValue(SyncEngine.tokenKey) ?? '';
    if (token.isEmpty) {
      return const SnapshotResult(
          error: 'مفيش حساب مربوط بالسيرفر على الموبايل ده. سجّل الدخول من شاشة المزامنة الأول.');
    }
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final name = 'nour-server-${now.year}-${two(now.month)}-${two(now.day)}'
        '-$two(now.hour)$two(now.minute).ndjson';
    final target = p.join(dir.path, name);
    var part = File('$target.part');

    var lines = 0;
    var bytes = 0;
    var resumed = false;
    final existing = await store.syncValue(partKey) ?? '';
    if (existing.isNotEmpty && File(existing).existsSync()) {
      part = File(existing);
      resumed = true;
      // What the earlier run had already written, counted from the file itself
      // so the counter he sees is the whole copy, not this run's share of it.
      final seen = await Isolate.run(() => _count(part.path));
      lines = seen.$1;
      bytes = seen.$2;
    } else {
      await store.setSyncValue(partKey, part.path);
      if (part.existsSync()) part.deleteSync();
      part.createSync(recursive: true);
    }
    onProgress?.call(lines, bytes);

    try {
      if (!resumed) {
        // One request, read as it comes: the first line says how many of each
        // entity the server holds, and each record after it is a line.
        final response = await client.stream(token, '/v1/snapshot?chunk=2000');
        if (response.statusCode >= 400) {
          throw SyncException('http ${response.statusCode}', response.statusCode);
        }
        final sink = part.openWrite(mode: FileMode.append);
        try {
          await for (final chunk in response.stream) {
            if (mayContinue != null && !mayContinue()) break;
            sink.add(chunk);
            bytes += chunk.length;
            for (final byte in chunk) {
              if (byte == 0x0A) lines++;
            }
            onProgress?.call(lines, bytes);
          }
        } finally {
          await sink.flush();
          await sink.close();
        }
      }
      // Anything the stream did not finish - because the line dropped or he
      // left the screen - is fetched page by page, from the last id written.
      await _finishWithHistory(part, token, onProgress: onProgress,
          mayContinue: mayContinue, seedLines: lines, seedBytes: bytes,
          count: (l, b) {
        lines = l;
        bytes = b;
      });
    } on SyncException catch (error) {
      return SnapshotResult(
          lines: lines,
          bytes: bytes,
          resumed: resumed,
          error: error.message.contains('http')
              ? 'السيرفر رفض الطلب (${error.message}). جرّب تاني بعد شوية.'
              : 'النت قطع والنسخة ناقصة. الملف محفوظ، ولو دوست تاني هيكمّل من آخر سطر وصل.');
    } on SocketException {
      return SnapshotResult(
          lines: lines,
          bytes: bytes,
          resumed: resumed,
          error: 'النت قطع والنسخة ناقصة. الملف محفوظ، ولو دوست تاني هيكمّل من آخر سطر وصل.');
    } catch (error) {
      return SnapshotResult(
          lines: lines,
          bytes: bytes,
          resumed: resumed,
          error: 'مقدرتش أنزّل النسخة. جرّب تاني.');
    }

    // Whole at last: the file takes its real name and the bookkeeping goes.
    final done = await part.rename(target);
    await store.setSyncValue(partKey, '');
    for (final entity in entities) {
      await store.setSyncValue(afterKey(entity), '');
      await store.setSyncValue(doneKey(entity), '');
    }
    return SnapshotResult(
        path: done.path, lines: lines, bytes: bytes, resumed: resumed);
  }

  /// The entities the stream already finished, and the id it reached in the
  /// one it did not: read from the tail of the file, off the painting thread.
  Future<void> _finishWithHistory(
    File part,
    String token, {
    void Function(int lines, int bytes)? onProgress,
    bool Function()? mayContinue,
    required int seedLines,
    required int seedBytes,
    required void Function(int lines, int bytes) count,
  }) async {
    final tail = await Isolate.run(() => _tail(part.path));
    for (final entity in tail.done) {
      await store.setSyncValue(doneKey(entity), '1');
    }
    if (tail.entity.isNotEmpty && tail.id.isNotEmpty) {
      await store.setSyncValue(afterKey(tail.entity), tail.id);
    }
    var lines = seedLines;
    var bytes = seedBytes;
    final sink = part.openWrite(mode: FileMode.append);
    try {
      for (final entity in entities) {
        if (await store.syncValue(doneKey(entity)) == '1') continue;
        var after = await store.syncValue(afterKey(entity)) ?? '';
        while (true) {
          if (mayContinue != null && !mayContinue()) return;
          final page = await client.history(token, entity, after: after, limit: 500);
          if (page.rows.isEmpty) break;
          for (final row in page.rows) {
            final line = jsonEncode(
                [entity, row['id'], row['rev'], row['payload']]);
            final encoded = utf8.encode('$line\n');
            sink.add(encoded);
            bytes += encoded.length;
            lines++;
            after = '${row['id']}';
          }
          await store.setSyncValue(afterKey(entity), after);
          await sink.flush();
          onProgress?.call(lines, bytes);
          count(lines, bytes);
          if (page.rows.length < 500) break;
        }
        sink.add(utf8.encode('{"t":"done","entity":"$entity"}\n'));
        await store.setSyncValue(doneKey(entity), '1');
        await sink.flush();
      }
      sink.add(utf8.encode('{"t":"end"}\n'));
    } finally {
      await sink.flush();
      await sink.close();
    }
    count(lines, bytes);
    onProgress?.call(lines, bytes);
  }
}

/// Lines and bytes already in the file.
(int, int) _count(String path) {
  final file = File(path);
  if (!file.existsSync()) return (0, 0);
  final bytes = file.lengthSync();
  var lines = 0;
  final raf = file.openSync();
  try {
    final buffer = List<int>.filled(64 * 1024, 0);
    var read = 0;
    while ((read = raf.readIntoSync(buffer)) > 0) {
      for (var i = 0; i < read; i++) {
        if (buffer[i] == 0x0A) lines++;
      }
    }
  } finally {
    raf.closeSync();
  }
  return (lines, bytes);
}

/// The last thing a cut-short file says: which entities finished, and the id
/// the stream had reached in the one it did not.
({Set<String> done, String entity, String id}) _tail(String path) {
  final file = File(path);
  if (!file.existsSync()) return (done: <String>{}, entity: '', id: '');
  final length = file.lengthSync();
  const window = 128 * 1024;
  final start = length > window ? length - window : 0;
  final raf = file.openSync();
  List<int> bytes;
  try {
    raf.setPositionSync(start);
    bytes = raf.readSync(length - start);
  } finally {
    raf.closeSync();
  }
  final text = utf8.decode(bytes, allowMalformed: true);
  final lines = text.split('\n');
  final done = <String>{};
  var entity = '';
  var id = '';
  for (final line in lines) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) continue;
    if (trimmed.startsWith('{"t":"done"')) {
      final match = RegExp(r'"entity":"([^"]+)"').firstMatch(trimmed);
      if (match != null) done.add(match.group(1)!);
      continue;
    }
    if (trimmed.startsWith('{"t":')) continue;
    if (trimmed.startsWith('[')) {
      try {
        final row = jsonDecode(trimmed) as List;
        if (row.length >= 4) {
          entity = '${row[0]}';
          id = '${row[1]}';
        }
      } catch (_) {
        // A line cut in half by the drop: the one before it is the truth.
      }
    }
  }
  return (done: done, entity: entity, id: id);
}
