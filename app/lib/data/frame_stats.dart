import 'dart:async';

import 'package:flutter/scheduler.dart';

/// How the app's own frames went this launch: how many, the worst build, the
/// worst raster, and how many ran past the budget of a 120 Hz screen. Cheap to
/// keep (three numbers per frame, no allocation of a list) and it is what tells
/// us whether the jank he feels is build time or paint time.
class FrameStats {
  static int frames = 0;
  static int overBudget = 0;
  static int worstBuildUs = 0;
  static int worstRasterUs = 0;
  static bool _watching = false;

  /// 120 Hz: 8,333 µs a frame. A frame past it is one he could feel.
  static const int budgetUs = 8333;

  static void watch() {
    if (_watching) return;
    _watching = true;
    SchedulerBinding.instance.addTimingsCallback((timings) {
      for (final timing in timings) {
        frames++;
        if (timing.totalSpan.inMicroseconds > budgetUs) overBudget++;
        if (timing.buildDuration.inMicroseconds > worstBuildUs) {
          worstBuildUs = timing.buildDuration.inMicroseconds;
        }
        if (timing.rasterDuration.inMicroseconds > worstRasterUs) {
          worstRasterUs = timing.rasterDuration.inMicroseconds;
        }
      }
    });
  }

  static Map<String, dynamic> get snapshot => {
        'frames': frames,
        'overBudget': overBudget,
        'budgetUs': budgetUs,
        'worstBuildUs': worstBuildUs,
        'worstRasterUs': worstRasterUs,
      };
}
