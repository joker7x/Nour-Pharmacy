import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/providers.dart';
import 'package:pharmacy_app/data/seed.dart';
import 'package:pharmacy_app/features/more/printer_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// The printer screen at 392, both states: nothing on the socket, and a device
/// that answers. The device below is fed to the screen through the same
/// channel the phone uses, so what the shot shows is what the screen draws for
/// those bytes — but it is simulated, not a printer on a cable.
const double kWidth = 392;
const double kHeight = 850;
const MethodChannel _usb = MethodChannel('nour.pharmacy/usb');

Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    final bytes = File(file).readAsBytesSync();
    arabic.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await arabic.load();
  final root = Platform.environment['FLUTTER_ROOT'] ?? '/downloads/toolchain/flutter';
  final icons = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
    await loader.load();
  }
}

Widget frame(Widget child, ProviderContainer container) => UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(kPalette),
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Directionality(textDirection: TextDirection.rtl, child: child),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadFonts);

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_usb, (call) async {
      if (call.method == 'list') return <dynamic>[];
      return null;
    });
  });

  Future<ProviderContainer> mount(WidgetTester tester) async {
    tester.view.physicalSize = const Size(kWidth * 2, kHeight * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final store = MemoryPharmacyStore(items: const [], vendors: const []);
    await tester.runAsync(() => loadStock(store));
    final container = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(frame(const PrinterScreen(), container));
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('nothing on the socket', (tester) async {
    await mount(tester);
    expect(find.text('مفيش جهاز متوصل'), findsWidgets);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screens/printer-empty.png'));
  });

  testWidgets('a device answers, and the label goes out', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_usb, (call) async {
      if (call.method == 'list') {
        return <dynamic>[
          <String, dynamic>{
            'name': 'XP-233B',
            'deviceName': '/dev/bus/usb/001/002',
            'vendorId': 0x1FC9,
            'productId': 0x2016,
            'manufacturer': 'Xprinter',
            'deviceClass': 0,
            'hasPermission': false,
            'interfaces': <dynamic>[
              <String, dynamic>{'class': 7, 'subclass': 1, 'endpoints': 2, 'bulkOut': 2},
            ],
          },
        ];
      }
      if (call.method == 'print') {
        final bytes = call.arguments['bytes'] as Uint8List;
        return <String, dynamic>{'written': bytes.length, 'endpoint': 2};
      }
      return null;
    });
    await mount(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screens/printer-attached.png'));
    // Drawing the label asks for a real frame, so the tap runs outside the
    // fake clock the rest of the test uses.
    await tester.runAsync(() async {
      await tester.tap(find.text('اطبع ليبل تجربة'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('اتبعت للطابعة'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screens/printer-sent.png'));
  });
}
