import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/seed.dart';

/// Where the import's seconds go: the unpacking and parsing of the export,
/// against the writing of it into the database.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('parse only, no database', () async {
    final memory = MemoryPharmacyStore();
    await loadStock(memory);
    final items = await memory.allItems();

    final watch = Stopwatch()..start();
    final bytes = File('assets/pharmafly-history-v2.tsv.gz').readAsBytesSync();
    final read = watch.elapsedMilliseconds;
    final chunks = gzip.decoder
        .bind(Stream.value(bytes))
        .transform(const SystemEncoding().decoder);
    final result =
        await PharmaFlyImporter(store: memory, items: items).run(chunks);
    watch.stop();
    // ignore: avoid_print
    print('PARSEONLY read=$read ms total=${watch.elapsedMilliseconds} ms '
        'tickets=${result.tickets} purchases=${result.purchases}');
  }, timeout: const Timeout(Duration(minutes: 5)));
}
