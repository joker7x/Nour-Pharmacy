import 'package:pharma_core/pharma_core.dart';

/// The browser build carries no history: nothing is imported there, and the
/// screens show whatever the store already holds.
Future<PharmaFlyImportResult?> importHistory(
  PharmacyStore store, {
  void Function(String section, int done)? onProgress,
}) async =>
    null;
