import 'package:flutter/material.dart';

import 'boot.dart';
import 'data/frame_stats.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // The first frame is this line, and nothing waits in front of it. Storage
  // and his old invoices are opened inside Boot, where a failure is a sentence
  // on the screen instead of a white window.
  FrameStats.watch();
  runApp(const Boot());
}
