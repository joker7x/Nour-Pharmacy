import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pharmacy_app/data/backup_files.dart';

/// Exporting a file has to end on Android's share sheet, not on a folder the
/// shop has to find. This drives the real path: a file on disk, the cache
/// copy, and the channel call the activity answers with ACTION_SEND.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory cache;
  late Directory work;
  final calls = <MethodCall>[];

  setUp(() async {
    calls.clear();
    cache = Directory.systemTemp.createTempSync('cache');
    work = Directory.systemTemp.createTempSync('work');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => cache.path,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('nour.pharmacy/share'),
      (call) async {
        calls.add(call);
        return null;
      },
    );
  });

  tearDown(() {
    cache.deleteSync(recursive: true);
    work.deleteSync(recursive: true);
  });

  test('the exported file lands in the cache and opens the share sheet',
      () async {
    final source = File(p.join(work.path, 'قالب.fld'));
    source.writeAsBytesSync([1, 2, 3, 4]);

    await BackupFiles.share(source.path, title: 'قالب.fld');

    expect(calls, hasLength(1));
    expect(calls.single.method, 'shareFile');
    final args = calls.single.arguments as Map;
    final shared = args['path'] as String;
    expect(shared, startsWith(cache.path),
        reason: 'the share sheet only gets a file the provider exposes');
    expect(File(shared).readAsBytesSync(), [1, 2, 3, 4],
        reason: 'the copy is the file, byte for byte');
    expect(args['title'], 'قالب.fld');
    expect(File(source.path).existsSync(), isTrue,
        reason: 'the original is never moved');
  });
}
