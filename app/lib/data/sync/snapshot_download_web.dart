import 'dart:io';

import 'package:pharma_core/pharma_core.dart';

import 'sync_client.dart';

/// The browser copy has no file to write and no cable to send it down.
class SnapshotResult {
  const SnapshotResult(
      {this.path, this.lines = 0, this.bytes = 0, this.error, this.resumed = false});
  final String? path;
  final int lines;
  final int bytes;
  final String? error;
  final bool resumed;
  bool get ok => path != null;
}

class SnapshotDownload {
  SnapshotDownload(this.store, this.client);
  final PharmacyStore store;
  final SyncClient client;

  Future<SnapshotResult> run(Directory dir,
          {void Function(int lines, int bytes)? onProgress,
          bool Function()? mayContinue}) async =>
      const SnapshotResult(error: 'تنزيل النسخة بيشتغل على الموبايل، مش على المتصفح.');
}
