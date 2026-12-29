import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pharma_core/native.dart';
import 'package:pharma_core/pharma_core.dart' show BackupInspection, PharmacyStore;

/// The two things that make the daily copy a backup instead of a comfort: a way
/// to take the file off the phone, and a way to put one back.
///
/// Nothing here writes over the shop until the picked file has been opened and
/// read, and the copy that was there is kept under its own name first.
class BackupFiles {
  static const MethodChannel _channel = MethodChannel('nour.pharmacy/share');

  /// Hands the file to Android's share sheet: WhatsApp to himself, Drive, a
  /// cable. The provider only exposes the cache folder, so the copy goes there
  /// first and the real one is never moved.
  static Future<void> share(String path, {String? title, String mime = 'application/octet-stream'}) async {
    final cache = await getTemporaryDirectory();
    final copy = File(p.join(cache.path, p.basename(path)));
    await File(path).copy(copy.path);
    await _channel.invokeMethod<void>('shareFile', {
      'path': copy.path,
      'mime': mime,
      'title': title ?? 'نسخة دفاتر الصيدلية',
    });
  }

  /// Moves the database that will not open out of the way, under its own name,
  /// and returns where it went. It is never deleted.
  static Future<String> moveBrokenAside() async {
    final documents = await getApplicationDocumentsDirectory();
    final file = File(p.join(documents.path, 'pharmacy.sqlite'));
    var kept = '';
    if (file.existsSync()) {
      kept = '${file.path}.broken-${DateTime.now().millisecondsSinceEpoch}';
      await file.rename(kept);
    }
    for (final suffix in ['-wal', '-shm']) {
      final side = File('${file.path}$suffix');
      if (side.existsSync()) side.deleteSync();
    }
    return kept;
  }

  /// When the newest copy in the backups folder was written, or null when
  /// there is none. The settings row says this instead of a question mark: he
  /// should be able to see that a copy exists, and how old it is.
  static Future<DateTime?> latest() async {
    final documents = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(documents.path, 'backups'));
    if (!dir.existsSync()) return null;
    DateTime? newest;
    for (final entity in dir.listSync()) {
      if (entity is! File) continue;
      if (!entity.path.endsWith('.db')) continue;
      final at = entity.statSync().modified;
      if (newest == null || at.isAfter(newest)) newest = at;
    }
    return newest;
  }

  /// Where the app keeps the database it opens.
  static Future<File> databaseFile() async {
    final documents = await getApplicationDocumentsDirectory();
    return File(p.join(documents.path, 'pharmacy.sqlite'));
  }

  /// Reads a picked file without touching anything: what it is, and what it
  /// holds.
  static BackupInspection inspect(String path) => inspectBackup(path);

  /// Keeps the shop as it stands before a restore, under its own name, in the
  /// same backups folder the daily copy lives in.
  static Future<String> keepCurrent(PharmacyStore store, DateTime at) async {
    String two(int v) => v.toString().padLeft(2, '0');
    final name = 'before-restore-${at.year}-${two(at.month)}-${two(at.day)}'
        '-${two(at.hour)}${two(at.minute)}.db';
    final documents = await getApplicationDocumentsDirectory();
    final path = p.join(documents.path, 'backups', name);
    await store.copyDatabaseTo(path);
    return path;
  }

  /// Puts the picked file where the app opens its database. Written beside the
  /// real name and renamed into place, so a copy cut short never leaves half a
  /// database where the shop should be.
  static Future<void> replaceDatabase(String pickedPath) async {
    final target = await databaseFile();
    final staging = File('${target.path}.incoming');
    await File(pickedPath).copy(staging.path);
    await staging.rename(target.path);
    // The old connection's write-ahead files belong to the old database.
    for (final suffix in ['-wal', '-shm']) {
      final side = File('${target.path}$suffix');
      if (side.existsSync()) {
        try {
          side.deleteSync();
        } catch (_) {}
      }
    }
  }

  /// Puts the kept copy back when a restore failed halfway.
  static Future<void> putBack(String keptPath) async {
    final target = await databaseFile();
    await File(keptPath).copy('${target.path}.incoming');
    await File('${target.path}.incoming').rename(target.path);
  }
}
