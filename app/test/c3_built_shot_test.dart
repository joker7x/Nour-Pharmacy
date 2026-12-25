import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/data/sync/sync_client.dart';
import 'package:pharmacy_app/data/sync/sync_providers.dart';
import 'package:pharmacy_app/features/boot/restore_screen.dart';
import 'package:pharmacy_app/widgets/common.dart' show todayKey;

Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    arabic.addFont(Future.value(
        ByteData.view(File(file).readAsBytesSync().buffer)));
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

class _Client extends SyncClient {
  @override
  Future<({int version, int count, List<Map<String, dynamic>> items})> catalog(
    String token, {
    int since = 0,
  }) async =>
      (version: 1, count: 0, items: const <Map<String, dynamic>>[]);
}

Item item(int id) => Item(
      id: id,
      itemCode: '100$id',
      name: 'صنف $id',
      parts: 10,
      salesPrice: Money.parse('10.00'),
      costPrice: Money.parse('7.00'),
      stockPacks: 3,
    );

PosTicket ticket(String n, String total) => PosTicket(
      id: 't$n',
      ticketNumber: n,
      type: 'cash',
      date: todayKey(DateTime.now()),
      time: '10:00',
      createdAt: todayKey(DateTime.now()),
      shiftId: 1,
      cashierName: 'محمد',
      lines: [SaleLine.price(id: 'l$n', item: item(1), packs: 1)],
      subtotal: Money.parse(total),
      discount: Money.zero,
      grandTotal: Money.parse(total),
      paidAmount: Money.parse(total),
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: 'completed',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  Future<void> shoot(
      WidgetTester tester, String name, MemoryPharmacyStore store) async {
    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
      storeProvider.overrideWithValue(store),
      syncClientProvider.overrideWithValue(_Client()),
    ]);
    addTearDown(container.dispose);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: UncontrolledProviderScope(
        container: container,
        child: RestoreScreen(onDone: () {}),
      ),
    ));
    await tester.pumpAndSettle();
    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    ui.Image? image;
    ByteData? data;
    await tester.runAsync(() async {
      image = await boundary.toImage(pixelRatio: 2);
      data = await image!.toByteData(format: ui.ImageByteFormat.png);
      image!.dispose();
    });
    final out = Directory('/downloads/proof/design')
      ..createSync(recursive: true);
    File('${out.path}/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    print('WROTE $name.png');
  }

  testWidgets('C3 as built', (tester) async {
    final store = MemoryPharmacyStore();
    await store.insertItems([for (var i = 1; i <= 1240; i++) item(i)]);
    for (final t in [
      ticket('49248', '3000000.00'),
      ticket('49249', '3000000.00'),
      ticket('49250', '120524.90'),
    ]) {
      await store.insertTicketIfAbsent(t);
    }
    await store.setSyncValue('sync.token', 'tok');
    await shoot(tester, 'C3-built', store);
  });

  testWidgets('C4 as built', (tester) async {
    final store = MemoryPharmacyStore();
    await shoot(tester, 'C4-built', store);
  });
}
