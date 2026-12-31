import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../../data/ai/voice_note.dart';
import '../../../theme/tokens.dart';

/// What the pharmacist handed over: a photo of the page, a voice note, or the
/// words of one. The reading screen takes it from here.
sealed class AiInvoiceInput {
  const AiInvoiceInput({this.fields = kReadFields});

  /// What he asked the reader to read. The item and its price are always read:
  /// without them a line is not a line. These three he can turn off, and a
  /// field he turned off is never read and never asked of him.
  final List<String> fields;
}

/// Every optional field, in the order the sheet shows them.
const List<String> kReadFields = ['packs', 'discount', 'expiry'];

const Map<String, String> kReadFieldLabels = {
  'packs': 'الكمية',
  'discount': 'الخصم',
  'expiry': 'الصلاحية',
};

class AiInvoicePhoto extends AiInvoiceInput {
  const AiInvoicePhoto(this.bytes, this.mime, {super.fields});

  final List<int> bytes;
  final String mime;
}

class AiInvoiceVoice extends AiInvoiceInput {
  const AiInvoiceVoice(this.bytes, {super.fields});

  final List<int> bytes;
}

class AiInvoiceWords extends AiInvoiceInput {
  const AiInvoiceWords(this.text, {super.fields});

  final String text;
}

/// The sheet that opens a supplier invoice by reading it: photo, voice note,
/// or the lines typed out. Nothing is read until he picks one.
Future<AiInvoiceInput?> showAiInvoiceSheet(BuildContext context) {
  return showModalBottomSheet<AiInvoiceInput>(
    context: context,
    isScrollControlled: true,
    backgroundColor: kPalette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (_) => const _AiInvoiceSheet(),
  );
}

class _AiInvoiceSheet extends StatefulWidget {
  const _AiInvoiceSheet();

  @override
  State<_AiInvoiceSheet> createState() => _AiInvoiceSheetState();
}

class _AiInvoiceSheetState extends State<_AiInvoiceSheet> {
  final Set<String> _fields = {...kReadFields};
  VoiceNote? _note;
  Timer? _ticker;
  int _seconds = 0;
  String? _error;

  @override
  void dispose() {
    _ticker?.cancel();
    _note?.cancel();
    super.dispose();
  }

  Future<void> _photo() async {
    const type = XTypeGroup(
      label: 'صور',
      extensions: ['jpg', 'jpeg', 'png', 'webp', 'heic'],
    );
    final file = await openFile(acceptedTypeGroups: const [type]);
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    if (bytes.isEmpty) {
      setState(() => _error = 'الصورة فاضية. جرّب صورة تانية.');
      return;
    }
    Navigator.of(context).pop(AiInvoicePhoto(bytes, _mimeFor(file.name),
        fields: kReadFields.where(_fields.contains).toList(growable: false)));
  }

  static String _mimeFor(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.heic')) return 'image/heic';
    return 'image/jpeg';
  }

  Future<void> _startVoice() async {
    final note = await VoiceNote.start();
    if (!mounted) return;
    if (note == null) {
      setState(() => _error = 'التطبيق محتاج إذن المايك عشان يسمعك.');
      return;
    }
    setState(() {
      _note = note;
      _seconds = 0;
      _error = null;
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
  }

  Future<void> _stopVoice() async {
    final note = _note;
    if (note == null) return;
    _ticker?.cancel();
    final bytes = await note.stop();
    if (!mounted) return;
    setState(() => _note = null);
    if (bytes == null) {
      setState(() => _error = 'مسمعناش حاجة. جرّب تاني وأنا سامعك.');
      return;
    }
    Navigator.of(context).pop(AiInvoiceVoice(bytes,
        fields: kReadFields.where(_fields.contains).toList(growable: false)));
  }

  Future<void> _cancelVoice() async {
    _ticker?.cancel();
    await _note?.cancel();
    if (!mounted) return;
    setState(() {
      _note = null;
      _seconds = 0;
    });
  }

  Future<void> _type() async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => const _WordsDialog(),
    );
    if (text == null || !mounted) return;
    if (text.trim().isEmpty) return;
    Navigator.of(context).pop(AiInvoiceWords(text.trim(),
        fields: kReadFields.where(_fields.contains).toList(growable: false)));
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final recording = _note != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 12, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: palette.line,
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 12),
          Text('فاتورة مورد جديدة',
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: palette.ink)),
          const SizedBox(height: 2),
          Text('هتتقرا وتتطابق مع أصنافك، ومفيش حفظ غير بعد مراجعتك',
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 11.5, color: palette.muted)),
          const SizedBox(height: 12),
          _ReadFields(
            chosen: _fields,
            onToggle: (field) => setState(() {
              if (_fields.contains(field)) {
                _fields.remove(field);
              } else {
                _fields.add(field);
              }
            }),
          ),
          const SizedBox(height: 14),
          if (recording)
            _RecordingCard(
              seconds: _seconds,
              onStop: _stopVoice,
              onCancel: _cancelVoice,
            )
          else ...[
            _SourceRow(
              title: 'صوّر الفاتورة',
              subtitle: 'كاميرا أو صورة من المعرض',
              icon: Icons.photo_camera_outlined,
              onTap: _photo,
            ),
            const SizedBox(height: 10),
            _SourceRow(
              title: 'فويس نوت',
              subtitle: 'اتكلم وأنا أحوّل الكلام لسطور',
              icon: Icons.mic_none_rounded,
              onTap: _startVoice,
            ),
            const SizedBox(height: 10),
            _SourceRow(
              title: 'اكتب',
              subtitle: 'لو الفاتورة صغيرة أو مش واضحة',
              icon: Icons.keyboard_outlined,
              onTap: _type,
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!,
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 12, color: palette.danger)),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
                color: palette.tint,
                borderRadius: BorderRadius.circular(12)),
            child: Text(
              'الصورة بتتقرا على الموبايل، ومش بتتخزن على السيرفر، وكل سطر بتوافق عليه قبل أي حفظ',
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 11, color: palette.muted, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

/// The three fields he can ask the reader to skip, before he takes the photo.
/// What he leaves on is read; what he turns off is not read and not asked.
class _ReadFields extends StatelessWidget {
  const _ReadFields({required this.chosen, required this.onToggle});

  final Set<String> chosen;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('المساعد يقرا:',
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: palette.ink)),
          Text('اللي تقفله مش هيتقرا ولا هيتطلب منك',
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 10.5, color: palette.muted)),
          const SizedBox(height: 8),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final field in kReadFields)
                  _FieldChip(
                    label: kReadFieldLabels[field] ?? field,
                    on: chosen.contains(field),
                    onTap: () => onToggle(field),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldChip extends StatelessWidget {
  const _FieldChip({required this.label, required this.on, required this.onTap});

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Material(
      color: on ? palette.tint : palette.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: on ? palette.accent : palette.line,
                  width: on ? 1.5 : 1)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(on ? Icons.check_rounded : Icons.remove_rounded,
                  size: 14, color: on ? palette.accent : palette.muted),
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                      color: on ? palette.accent : palette.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.line),
          ),
          child: Row(
            children: [
              // The icon sits on the right, the way the rest of the app reads.
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                    color: palette.tint,
                    borderRadius: BorderRadius.circular(13)),
                child: Icon(icon, size: 22, color: palette.ink),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(title,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: palette.ink)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: 11, color: palette.muted)),
                  ],
                ),
              ),
              Icon(Icons.chevron_left_rounded,
                  size: 20, color: palette.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordingCard extends StatelessWidget {
  const _RecordingCard({
    required this.seconds,
    required this.onStop,
    required this.onCancel,
  });

  final int seconds;
  final VoidCallback onStop;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final clock =
        '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.warm,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.graphic_eq_rounded, size: 20, color: palette.onWarm),
              const SizedBox(width: 8),
              Text('بتسمعك…',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: palette.onWarm)),
              const Spacer(),
              Text(clock,
                  style: TextStyle(
                      fontSize: 13,
                      color: palette.onWarm,
                      fontFeatures: const [FontFeature.tabularFigures()])),
            ],
          ),
          const SizedBox(height: 6),
          Text('قول الصنف والعلب والخصم والصلاحية، وأنا أحوّلهم لسطور',
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 11, color: palette.onWarm)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: FilledButton(
                    onPressed: onStop,
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.warn,
                      foregroundColor: palette.onAccent,
                    ),
                    child: const Text('خلصت، اقرا الفاتورة',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 88,
                height: 46,
                child: OutlinedButton(
                  onPressed: onCancel,
                  style: OutlinedButton.styleFrom(
                      foregroundColor: palette.ink),
                  child: const Text('إلغاء', style: TextStyle(fontSize: 13)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WordsDialog extends StatefulWidget {
  const _WordsDialog();

  @override
  State<_WordsDialog> createState() => _WordsDialogState();
}

class _WordsDialogState extends State<_WordsDialog> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return AlertDialog(
      backgroundColor: palette.surface,
      title: Text('اكتب سطور الفاتورة',
          style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.w700, color: palette.ink)),
      content: TextField(
        controller: _text,
        autofocus: true,
        maxLines: 5,
        minLines: 3,
        textAlign: TextAlign.right,
        style: TextStyle(fontSize: 14, color: palette.ink),
        decoration: InputDecoration(
          hintText: 'اوجمنتين 10 علب خصم 15 صلاحية 6/2028',
          hintStyle: TextStyle(fontSize: 12.5, color: palette.muted),
          filled: true,
          fillColor: palette.tint,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: palette.line)),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('إلغاء',
              style: TextStyle(fontSize: 13, color: palette.muted)),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_text.text),
          child: const Text('اقرا', style: TextStyle(fontSize: 13.5)),
        ),
      ],
    );
  }
}
