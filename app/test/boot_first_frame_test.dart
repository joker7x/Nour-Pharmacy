import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/boot.dart';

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
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('بنستورد فواتيرك القديمة'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('ten seconds of silence says so instead of waiting forever',
      (tester) async {
    final never = Completer<List<Override>>();
    await tester.pumpWidget(MaterialApp(home: Boot(open: () => never.future)));
    await tester.pump();
    expect(find.text('بياخد وقت أطول من المعتاد…'), findsNothing);
    await tester.pump(const Duration(seconds: 11));
    expect(find.text('بياخد وقت أطول من المعتاد…'), findsOneWidget);
    expect(find.text('حاول تاني'), findsNothing);
  });
}
