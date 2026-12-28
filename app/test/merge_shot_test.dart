import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/native.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/features/more/merge_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    arabic.addFont(
        Future.value(ByteData.view(File(file).readAsBytesSync().buffer)));
  }
  await arabic.load();
  final root =
      Platform.environment['FLUTTER_ROOT'] ?? '/downloads/toolchain/flutter';
  final icons =
      File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
    await loader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  testWidgets('merge screen as built, real numbers', (tester) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    SmartMergePlan? plan;
    await tester.runAsync(() async {
      final db = PharmacyDatabase.open('/tmp/shotdb');
      final store = DriftPharmacyStore(db);
      final items = await store.allItems();
      final text = File('/downloads/druglist-ad09c002-e4d38b4d.csv')
          .readAsStringSync();
      plan = planSmartMerge(items, parseDrugList(text),
          strictness: MergeStrictness.strict);
      print('PLAN rows=${plan!.rowsRead} code=${plan!.matchedByBarcode} '
          'name=${plan!.matchedByName} refused=${plan!.refused.length} '
          'un=${plan!.unmatchedItems} touched=${plan!.itemsTouched} '
          'fields=${plan!.fieldsFilled} prices=${plan!.priceHigher} '
          'barcodes=${plan!.barcodes.length} byField=${plan!.byField}');
      await db.close();
    });

    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: ProviderScope(
        overrides: [
          storeProvider.overrideWithValue(MemoryPharmacyStore()),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(kPalette),
          home: MergeScreen(debugPlan: plan),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    ByteData? data;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
    });
    final out = Directory('/downloads/proof/merge')..createSync(recursive: true);
    final before = File('${out.path}/merge-before.png')
      ..writeAsBytesSync(data!.buffer.asUint8List());
    print('WROTE ${before.path} ${before.lengthSync()} bytes');

    // The state he sees after the merge ran: how many were filled and where
    // the copy of his books went.
    final key2 = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key2,
      child: ProviderScope(
        overrides: [
          storeProvider.overrideWithValue(MemoryPharmacyStore()),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(kPalette),
          home: MergeScreen(
            debugPlan: plan,
            debugWritten: plan!.itemsTouched,
            debugBackupPath:
                '/data/user/0/com.corely.pharmacy_app/app_flutter/backups/'
                    'nour-backup-2026-12-28-1900.db',
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final b2 = key2.currentContext!.findRenderObject() as RenderRepaintBoundary;
    ByteData? d2;
    await tester.runAsync(() async {
      final image = await b2.toImage(pixelRatio: 2);
      d2 = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
    });
    final after = File('${out.path}/merge-after.png')
      ..writeAsBytesSync(d2!.buffer.asUint8List());
    print('WROTE ${after.path} ${after.lengthSync()} bytes');
  });
}
