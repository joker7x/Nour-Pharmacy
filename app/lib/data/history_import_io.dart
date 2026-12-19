import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:pharma_core/pharma_core.dart';

/// The asset his history shipped as, gzipped so the install stays small.
const String kHistoryAsset = 'assets/pharmafly-history-v1.json.gz';

/// Unpacks the export as it reads it and writes it in batches, so the 24.6 MB
/// never sits in memory as one string.
///
/// It runs once: the flag is written only after every row landed, so a run
/// that is cut short starts again next time and writes nothing twice.
Future<PharmaFlyImportResult?> importHistory(
  PharmacyStore store, {
  void Function(String section, int done)? onProgress,
}) async {
  final settings = await store.appSettings();
  if (settings['history.v1'] == 'done') return null;

  final data = await rootBundle.load(kHistoryAsset);
  final bytes =
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  final chunks =
      gzip.decoder.bind(Stream.value(bytes)).transform(utf8.decoder);
  final items = await store.allItems();

  final result = await PharmaFlyImporter(store: store, items: items)
      .run(chunks, onProgress: onProgress);
  await store.setAppSetting('history.v1', 'done');
  return result;
}
