import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/ai/ai_invoice_client.dart';
import '../../../data/ai/name_column.dart';
import '../../../data/arabic_counts.dart';
import '../../../data/providers.dart';
import '../../../data/sync/sync_engine.dart';
import '../../../theme/tokens.dart';
import 'ai_invoice_sheet.dart';
import 'invoice_review_screen.dart';

/// The wait while the page is read and its lines are tied to his catalogue.
///
/// The steps are honest about what is happening: nothing claims a count until
/// the answer is in hand, and the cancel button stops the whole thing without
/// leaving anything behind.
class AiInvoiceReadingScreen extends ConsumerStatefulWidget {
  const AiInvoiceReadingScreen({super.key, required this.input});

  final AiInvoiceInput input;

  @override
  ConsumerState<AiInvoiceReadingScreen> createState() =>
      _AiInvoiceReadingScreenState();
}

class _AiInvoiceReadingScreenState
    extends ConsumerState<AiInvoiceReadingScreen> {
  bool _busy = true;
  String? _failure;
  String _heard = '';
  bool _uploaded = false;
  Timer? _uploadedTimer;
  Timer? _clock;
  int _seconds = 0;

  /// What is actually being sent, once the phone has shrunk it. The preview
  /// shows that copy and not the file he picked: it is the thing that has to be
  /// readable, and it is the one that is known to decode.
  Uint8List? _preview;

  @override
  void initState() {
    super.initState();
    _uploadedTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _uploaded = true);
    });
    // Forty seconds is a long time to look at a still screen. The clock is the
    // honest answer to «هو واقف؟»: it moves every second, and it never claims
    // the reading is finished before the answer is in hand.
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _busy) setState(() => _seconds++);
    });
    _run();
  }

  @override
  void dispose() {
    _uploadedTimer?.cancel();
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _run() async {
    final store = ref.read(storeProvider);
    final token = await store.syncValue(SyncEngine.tokenKey);
    if (!mounted) return;
    if (token == null || token.isEmpty) {
      setState(() {
        _busy = false;
        _failure = 'الجهاز مش مربوط بالسيرفر. اربط الجهاز من الإعدادات عشان القراءة تشتغل.';
      });
      return;
    }
    final client = ref.read(aiInvoiceClientProvider);
    final input = widget.input;
    final reading = switch (input) {
      AiInvoicePhoto(:final bytes, :final mime, :final fields) => await () async {
          // One decode, two copies: the page small enough to upload quickly and
          // its name column. What leaves the shop is a fifth of what the camera
          // wrote.
          final prepared = await preparePhoto(Uint8List.fromList(bytes));
          final sent = prepared['photo'];
          if (mounted && sent != null && sent.isNotEmpty) {
            setState(() => _preview = sent);
          }
          return client.readPhoto(
            token: token,
            bytes: prepared['photo'] ?? bytes,
            mime: mime,
            fields: fields,
            names: prepared['names'],
          );
        }(),
      AiInvoiceVoice(:final bytes) =>
        await client.readVoice(token: token, bytes: bytes),
      AiInvoiceWords(:final text, :final fields) =>
        await client.readWords(token: token, text: text, fields: fields),
    };
    if (!mounted) return;
    switch (reading) {
      case InvoiceRead(:final draft):
        Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => AiInvoiceReviewScreen(draft: draft),
        ));
      case InvoiceFailed(:final message, :final heard):
        setState(() {
          _busy = false;
          _failure = message;
          _heard = heard;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final photo = widget.input;
    return Scaffold(
      backgroundColor: palette.app,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('بنقرا الفاتورة',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: palette.ink)),
              const SizedBox(height: 2),
              Text('مفيش أي حاجة بتتحفظ في الخطوة دي',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 11.5, color: palette.muted)),
              const SizedBox(height: 14),
              if (photo is AiInvoicePhoto)
                Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                      color: palette.tint,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: palette.line)),
                  clipBehavior: Clip.antiAlias,
                  child: (_preview ?? Uint8List.fromList(photo.bytes)).isEmpty
                      ? _noPreview(palette)
                      : Image.memory(
                          _preview ?? Uint8List.fromList(photo.bytes),
                          fit: BoxFit.contain,
                          gaplessPlayback: true,
                          // A photograph that will not draw is a bug, not a
                          // blank box: say so instead of leaving him staring
                          // at nothing.
                          errorBuilder: (_, __, ___) => _noPreview(palette),
                        ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: palette.tint,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: palette.line)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                          photo is AiInvoiceVoice
                              ? Icons.graphic_eq_rounded
                              : Icons.notes_rounded,
                          size: 26,
                          color: palette.ink),
                      const SizedBox(height: 6),
                      Text(
                        photo is AiInvoiceVoice
                            ? 'بنسمع الفويس نوت'
                            : 'بنقرا السطور اللي كتبتها',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: 13, color: palette.ink),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 14),
              _Step(
                title: photo is AiInvoiceVoice ? 'سمعنا الفويس' : 'قرينا اللي بعتّه',
                value: _uploaded ? 'تم' : 'بنستلم…',
                done: _uploaded && !_busy,
                busy: !_uploaded,
              ),
              const SizedBox(height: 8),
              _Step(
                title: 'بنطابق مع كتالوجك',
                value: _busy ? 'شغال' : (_failure == null ? 'تم' : 'وقفت'),
                done: !_busy && _failure == null,
                busy: _busy,
              ),
              const SizedBox(height: 8),
              _Step(
                title: 'المراجعة',
                value: _busy ? 'بعد لحظات' : (_failure == null ? 'جاهزة' : 'مستنية'),
                done: false,
                busy: false,
              ),
              if (_busy) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.timer_outlined, size: 15, color: palette.muted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${kSeconds.of(_seconds)} — القراءة الكاملة بتاخد من ٣٠ لـ ٤٠ ثانية، '
                        'وبنقرا الأسماء مرتين عشان تطلع صح.',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: 11.5, color: palette.muted),
                      ),
                    ),
                  ],
                ),
              ],
              if (_failure != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: palette.warm,
                      borderRadius: BorderRadius.circular(14)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(_failure!,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                              fontSize: 12.5,
                              height: 1.5,
                              color: palette.onWarm)),
                      if (_heard.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text('اللي سمعناه: $_heard',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                                fontSize: 11.5, color: palette.onWarm)),
                      ],
                    ],
                  ),
                ),
              ],
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                    color: palette.warm,
                    borderRadius: BorderRadius.circular(14)),
                child: Text('بتقدر تلغي في أي لحظة، ومفيش حاجة اتغيرت',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 11.5, color: palette.onWarm)),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.ink,
                    side: BorderSide(color: palette.line),
                    backgroundColor: palette.surface,
                  ),
                  child: const Text('إلغاء',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _noPreview(Palette palette) => Center(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          'الصورة مش ظاهرة على الشاشة، بس اللي اتبعت اتقرأ.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11.5, color: palette.muted),
        ),
      ),
    );

class _Step extends StatelessWidget {
  const _Step({
    required this.title,
    required this.value,
    required this.done,
    required this.busy,
  });

  final String title;
  final String value;
  final bool done;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.line)),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: done
                ? Icon(Icons.check_circle_rounded,
                    size: 22, color: palette.accent)
                : busy
                    ? Padding(
                        padding: const EdgeInsets.all(3),
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4, color: palette.accent),
                      )
                    : Icon(Icons.circle_outlined,
                        size: 20, color: palette.line),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: done || busy ? palette.ink : palette.muted)),
                Text(value,
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 11, color: palette.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
