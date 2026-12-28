import 'dart:io';
import 'dart:isolate';

import 'package:pharma_core/pharma_core.dart';

/// Reads the drug list and plans the merge on another thread.
///
/// A 9.5 MB file is 27,026 rows, and planning them is a second of work: on the
/// thread that draws the page that is a frozen screen. Everything heavy is
/// here instead, so the spinner keeps turning while it thinks.
Future<SmartMergePlan> planMergeOffThread(String path, List<Item> items) =>
    Isolate.run(() {
      final rows = parseDrugList(File(path).readAsStringSync());
      return planSmartMerge(items, rows, strictness: MergeStrictness.strict);
    });
