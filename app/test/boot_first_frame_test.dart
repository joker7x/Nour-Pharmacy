import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/boot.dart';
import 'package:pharmacy_app/features/home/home_screen.dart';
import 'package:pharmacy_app/features/boot/home_skeleton.dart';
import 'package:pharmacy_app/data/providers.dart';

/// A store that will not open, the way a damaged file behaves: the first read
/// throws, and nothing else in the app ever gets a row.
class _BrokenStore extends MemoryPharmacyStore {
  @override
  Future<Map<String, String>> appSettings() async =>
      throw StateError('database disk image is malformed');
}

/// A file that answers, but slowly: every read of his shop takes seconds. The
/// counter still comes first, because nothing on the way to it asks.
class _SlowStore extends MemoryPharmacyStore {
  int asked = 0;

  Future<T> _slow<T>(T value) async {
    asked += 1;
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return value;
  }

  @override
  Future<Map<String, String>> appSettings() => _slow(<String, String>{});

  @override
  Future<String?> syncValue(String key) => _slow<String?>(null);

  @override
  Future<int> itemsPageCount({bool inStockOnly = false}) => _slow(0);

  @override
  Future<int> itemsInStockCount() => _slow(0);

  @override
  Future<int> ticketCount({String? date}) => _slow(0);
}

/// The build that cost him an hour: the window sat on the Flutter logo because
/// the first frame waited for the database. This proves it cannot happen
/// again — the boot screen is on the glass while storage is still opening.
void main() {
  testWidgets('the first frame renders while storage is still opening',
      (tester) async {
    final never = Completer<List<Override>>();
    await tester.pumpWidget(MaterialApp(home: Boot(open: () => never.future)));
    await tester.pump();

    // Storage has not answered, and the screen is already there.
    expect(never.isCompleted, isFalse);
    // His counter, from constants, with the strip along the top: the numbers
    // are grey bars until they land.
    expect(find.byType(HomeSkeleton), findsOneWidget);
    expect(find.text('بنجهّز الأصناف'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('a file that will not open still lands on the way out',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Boot(
          open: () async =>
              [storeProvider.overrideWithValue(_BrokenStore())]),
    ));
    // The counter comes up first, then the file is proven open behind it.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('دفاترك مش راضية تتفتح'), findsOneWidget);
    expect(find.text('رجّع نسخة'), findsOneWidget);
    expect(find.text('ابدأ من جديد'), findsOneWidget);
  });

  testWidgets('his counter is up before anything reads his shop',
      (tester) async {
    // Every read takes five seconds. He still sees his counter on the second
    // frame: the questions about his shelf are asked behind it, not in front
    // of it. This is the freeze he reported - the shelf loaded in full before
    // the first screen.
    final store = _SlowStore();
    await tester.pumpWidget(MaterialApp(
      home: Boot(open: () async => [storeProvider.overrideWithValue(store)]),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(HomeSkeleton), findsNothing);

    // Let the slow reads finish so nothing is left pending behind the test.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
  });

  testWidgets('ten seconds of silence says so instead of waiting forever',
      (tester) async {
    final never = Completer<List<Override>>();
    await tester.pumpWidget(MaterialApp(home: Boot(open: () => never.future)));
    await tester.pump();
    expect(find.text('بياخد وقت أطول من المعتاد'), findsNothing);
    await tester.pump(const Duration(seconds: 11));
    expect(find.text('بياخد وقت أطول من المعتاد'), findsOneWidget);
  });
}
