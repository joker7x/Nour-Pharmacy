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
import 'package:pharmacy_app/features/more/sync_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';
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
  _Client(this.tickets, this.items, this.total);
  final int tickets;
  final int items;
  final double total;

  @override
  Future<Map<String, dynamic>> summary(String token) async => {
        'ok': true,
        'tickets': tickets,
        'cashTotal': total,
        'entities': [
          {'entity': 'item', 'n': items},
          {'entity': 'purchase', 'n': 0},
        ],
      };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  testWidgets('the mirror as built', (tester) async {
    final item = Item(
      id: 1,
      itemCode: '1',
      name: 'صنف',
      parts: 10,
      salesPrice: Money.parse('87.50'),
      costPrice: Money.parse('62.00'),
      stockPacks: 5,
    );
    final store = MemoryPharmacyStore(items: [item]);
    for (var i = 1; i <= 12; i++) {
      await store.insertTicketIfAbsent(PosTicket(
        id: 't$i',
        ticketNumber: '$i',
        type: 'cash',
        date: todayKey(DateTime.now()),
        time: '10:00',
        createdAt: todayKey(DateTime.now()),
        shiftId: 1,
        cashierName: 'محمد',
        lines: [SaleLine.price(id: 'l$i', item: item, packs: 1)],
        subtotal: Money.parse('87.50'),
        discount: Money.zero,
        grandTotal: Money.parse('87.50'),
        paidAmount: Money.parse('87.50'),
        changeAmount: Money.zero,
        paymentMethod: 'cash',
        status: 'completed',
      ));
    }
    await store.setSyncValue('sync.token', 'tok');

    tester.view.physicalSize = const Size(392 * 2, 850 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
      storeProvider.overrideWithValue(store),
      syncClientProvider.overrideWithValue(_Client(12, 1, 1050.0)),
    ]);
    addTearDown(container.dispose);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(kPalette),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: SyncScreen(),
          ),
        ),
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
    File('${out.path}/sync-mirror.png')
        .writeAsBytesSync(data!.buffer.asUint8List());
    print('WROTE sync-mirror.png');
  });
}
