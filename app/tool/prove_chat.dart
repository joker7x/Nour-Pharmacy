import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/chat/chat_client.dart';
import 'package:pharmacy_app/features/chat/chat_screen.dart';
import 'package:pharmacy_app/theme/theme.dart';
import 'package:pharmacy_app/theme/tokens.dart';

/// The chat screen as the phone draws it, photographed from the real widgets
/// with canned data — the same four states the design was approved on.
///
///   flutter test tool/prove_chat.dart
///
/// It writes `/downloads/chat/chat-*.png` at 390 × 844 @3x.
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
}

/// A photograph of a supplier invoice, drawn here so the bubble has something
/// in it: white paper, a supplier head, and rows of grey print.
Future<Uint8List> receiptPhoto() async {
  const w = 720.0;
  const h = 900.0;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder, const Rect.fromLTWH(0, 0, w, h));
  canvas.drawRect(const Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFFE3E7EC));
  canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(40, 40, w - 80, h - 80), const Radius.circular(14)),
      Paint()..color = Colors.white);
  final grey = Paint()..color = const Color(0xFFC9D2DD);
  canvas.drawRect(const Rect.fromLTWH(80, 90, 220, 16), grey);
  canvas.drawRect(const Rect.fromLTWH(w - 220, 90, 140, 16), Paint()..color = const Color(0xFF9AA6B4));
  for (var i = 0; i < 13; i++) {
    final y = 160.0 + i * 52;
    canvas.drawRect(Rect.fromLTWH(80, y, w - 260 - (i % 4) * 40, 11), grey);
    canvas.drawRect(Rect.fromLTWH(w - 180, y, 60, 11), grey);
  }
  canvas.drawRect(const Rect.fromLTWH(w - 240, h - 120, 160, 14), Paint()..color = const Color(0xFFE0A33A));
  final image = await recorder.endRecording().toImage(w.toInt(), h.toInt());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

Future<void> shoot(WidgetTester tester, String name, Widget child) async {
  final key = GlobalKey();
  await tester.pumpWidget(ProviderScope(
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
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: RepaintBoundary(key: key, child: child),
      ),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 60));
  final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 3);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final out = File('/downloads/chat/$name.png');
  out.parent.createSync(recursive: true);
  out.writeAsBytesSync(bytes!.buffer.asUint8List());
}

ChatMessage msg(
  String id,
  int seq,
  String role,
  String kind, {
  String text = '',
  Map<String, dynamic>? data,
  String status = 'answered',
  int minutesAgo = 2,
}) =>
    ChatMessage(
      id: id,
      seq: seq,
      role: role,
      kind: kind,
      text: text,
      status: status,
      at: DateTime.now().subtract(Duration(minutes: minutesAgo)),
      data: data,
    );

const draftOpen = ChatDraft(
  lines: 16,
  matched: 13,
  choice: 3,
  missing: 0,
  total: 2002.08,
  saved: false,
  supplier: 'جي إس فارم',
  number: '113909',
);

const draftAfter = ChatDraft(
  lines: 15,
  matched: 15,
  choice: 0,
  missing: 0,
  total: 1875.66,
  saved: false,
  supplier: 'جي إس فارم',
  number: '113909',
);

Map<String, dynamic> invoiceData({int matched = 13, int choice = 3}) => {
      'card': 'invoice',
      'supplier': 'جي إس فارم',
      'number': '113909',
      'lines': 16,
      'matched': matched,
      'choice': choice,
      'missing': 0,
      'total': 2002.08,
      'items': [
        for (var i = 0; i < 16; i++)
          {
            'no': i + 1,
            'name': [
              'جابيماش ٨٠٠ مجم ٣٠ قرص',
              'تاريفيد ٢٠٠ مجم ١٠ قرص',
              'اوجمنتين ٤٥٧ مجم/٥ مل معلق ٧٠ مل',
              'اتوموريلاكس شراب ٢٠ مجم/٥ مل ١٠٠ مل',
              'اميبرامين ٢٥ مجم ٥٠ قرص',
              'فلوب ١٠٠ مجم ٦ اقراص',
              'ديلتافيد',
              'يو ريتشي بانثينول كريم ٥٠ جم',
              'هيمسمارت شراب ١٢٠ مل',
              'فوربيودس ٤٠٠/١٢ مكجم ٦٠ كبسولة',
              'كابوتين ٥٠ مجم ١٠ قرص',
              'كونفاجران ٥٠ مجم ٣٠ كبسولة',
              'ميبافيوران ٥٠ مجم ٢٠ كبسولة',
              'افيروكوكسيب ٩٠ مجم ٢٠ قرص',
              'دايجست ايز ٢٠ كبسولة',
              'سيليبكس ٣٠ كبسولة',
            ][i],
            'packs': 1,
            'cost': 100.0,
            'discount': 0,
            'total': 100.0,
            'status': i == 6 ? 'choice' : (i > 12 ? 'choice' : 'matched'),
          },
      ],
    };

Map<String, dynamic> choiceData() => {
      'card': 'choice',
      'line': 7,
      'name': 'ديلتافيد',
      'packs': 2,
      'cost': 100.0,
      'discount': 29,
      'lineTotal': 142.0,
      'total': 2002.08,
      'remaining': 3,
      'candidates': [
        {
          'id': 'a1',
          'name': 'DILTAFID 20ML',
          'nameAr': 'ديلتافيد ٢٠ مل',
          'cost': 100.0,
          'percent': 87,
        },
        {
          'id': 'a2',
          'name': 'DILTAFID 30ML',
          'nameAr': 'ديلتافيد ٣٠ مل',
          'cost': 100.0,
          'percent': 71,
        },
      ],
    };

Map<String, dynamic> resultData() => {
      'card': 'result',
      'actions': ['حذف السطر ٧', 'خصم السطر ٢ = 15%'],
      'diff': [
        {'no': 7, 'name': 'ديلتافيد', 'before': 142.0, 'after': 0.0, 'delta': -142.0},
        {'no': 2, 'name': 'تاريفيد ٢٠٠ مجم ١٠ قرص', 'before': 54.12, 'after': 69.70, 'delta': 15.58},
      ],
      'totals': {'before': 2002.08, 'after': 1875.66, 'delta': -126.42},
      'lines': 15,
      'matched': 15,
      'choice': 0,
      'missing': 0,
      'saved': false,
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  testWidgets('the chat: empty, photo, choice, command', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final photo = await receiptPhoto();
    final photos = {'m-photo': photo};

    await shoot(
      tester,
      'chat-1-empty',
      const ChatScreen.preview(previewMessages: [], previewDraft: null),
    );

    await shoot(
      tester,
      'chat-2-photo',
      ChatScreen.preview(
        previewPhotos: photos,
        previewDraft: draftOpen,
        previewMessages: [
          msg('m-photo', 1, 'user', 'photo', status: 'delivered'),
          msg('m-say', 2, 'assistant', 'text', minutesAgo: 2,
              text: 'قرأت ١٦ سطر من الصورة. طابقت ١٣ على كتالوجك، وفاضل ٣ محتاجين اختيارك.'),
          msg('m-card', 3, 'assistant', 'card', data: invoiceData(), minutesAgo: 1),
        ],
      ),
    );

    await shoot(
      tester,
      'chat-3-choice',
      ChatScreen.preview(
        previewPhotos: photos,
        previewDraft: draftOpen,
        previewMessages: [
          msg('m-photo', 1, 'user', 'photo', status: 'answered', minutesAgo: 4),
          msg('m-say', 2, 'assistant', 'text', minutesAgo: 3,
              text: 'قرأت ١٦ سطر من الصورة. طابقت ١٣ على كتالوجك، وفاضل ٣ محتاجين اختيارك.'),
          msg('m-card', 3, 'assistant', 'card', data: invoiceData(), minutesAgo: 3),
          msg('m-choice', 4, 'assistant', 'card', data: choiceData(), minutesAgo: 1),
        ],
      ),
    );

    await shoot(
      tester,
      'chat-4-command',
      ChatScreen.preview(
        previewPhotos: photos,
        previewDraft: draftAfter,
        previewMessages: [
          msg('m-photo', 1, 'user', 'photo', status: 'answered', minutesAgo: 6),
          msg('m-cmd', 2, 'user', 'text', minutesAgo: 2,
              text: 'شيل السطر ٧ والخصم على السطر ٢ يبقى ١٥'),
          msg('m-res', 3, 'assistant', 'card', data: resultData(), minutesAgo: 1),
        ],
      ),
    );

    // A message still on its way: what he sees while the answer is being read.
    await shoot(
      tester,
      'chat-5-waiting',
      ChatScreen.preview(
        previewPhotos: photos,
        previewDraft: draftOpen,
        previewMessages: [
          msg('m-photo', 1, 'user', 'photo', status: 'delivered', minutesAgo: 1),
        ],
      ),
    );
  });
}
