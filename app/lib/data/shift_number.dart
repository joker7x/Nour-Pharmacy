import 'package:pharma_core/pharma_core.dart';

/// The number the open shift carries: the last closed shift's number plus one,
/// or 1 for a shop that has never closed one.
///
/// Home, المزيد and الورديات all show this number, and a man reconciling a
/// drawer needs it to be one number: home used to print a hard-coded 1 while
/// الورديات said 13.
Future<int> shiftNumberFor(PharmacyStore store) async {
  final previous = await store.closedShifts(limit: 5);
  return previous.isEmpty ? 1 : previous.first.number + 1;
}
