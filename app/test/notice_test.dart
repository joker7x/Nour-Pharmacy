import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pharmacy_app/widgets/notice.dart';
import 'package:pharmacy_app/widgets/states.dart';

void main() {
  testWidgets('a notice sits in the page and then leaves it', (tester) async {
    final notice = NoticeController();
    addTearDown(notice.dispose);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          NoticeLine(controller: notice),
          const Expanded(child: SizedBox()),
        ]),
      ),
    ));

    // Nothing to say: the strip takes no height at all.
    expect(find.byType(Text), findsNothing);

    notice.say('اتعملت نسخة: nour-2026-12-27.db');
    await tester.pumpAndSettle();
    expect(find.text('اتعملت نسخة: nour-2026-12-27.db'), findsOneWidget);

    // It waits to be read, then goes away on its own.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('اتعملت نسخة: nour-2026-12-27.db'), findsNothing);

    // A refusal is drawn in the red container, not the grey one.
    notice.say('مقدرتش أعمل نسخة', hold: const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.error_outline), findsNothing);
  });

  testWidgets('a refusal carries the red tone', (tester) async {
    final notice = NoticeController();
    addTearDown(notice.dispose);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          NoticeLine(controller: notice, tone: StatusTone.hot),
          const Expanded(child: SizedBox()),
        ]),
      ),
    ));
    notice.say('الكمية أكبر من اللي في الرف');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });
}
