import 'package:pharma_core/pharma_core.dart';

/// How a download is going, as it goes: what is arriving, how many rows are
/// in, how many the server said to expect, and how many bytes have landed.
typedef SnapshotProgress = void Function(
    String what, int rows, int total, int bytes);

/// The browser build has no socket to stream from; it takes the paged path.
Future<({int items, int vendors, int tickets, int purchases, int version})>
    importSnapshot(
  PharmacyStore store,
  String baseUrl,
  String token, {
  SnapshotProgress? onProgress,
}) async =>
    throw UnsupportedError('snapshot_import');
