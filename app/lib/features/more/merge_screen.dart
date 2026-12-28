import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/arabic_counts.dart';
import '../../data/backup.dart';
import 'merge_plan_io.dart';
import '../../data/error_text.dart';
import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/states.dart';
import '../../widgets/notice.dart';
import '../../widgets/sub_page.dart';

/// Merging an outside drug list into his own shelf.
///
/// The order on this page is the promise: the file is read, the plan is shown
/// before anything is written, a full copy of his books is taken, and only then
/// does a single field change. What the file does not know about is never
/// touched.
class MergeScreen extends ConsumerStatefulWidget {
  const MergeScreen({
    super.key,
    this.debugPlan,
    this.debugBackupPath,
    this.debugWritten,
  });

  /// Lets a render test show the numbers without the phone's file picker.
  @visibleForTesting
  final SmartMergePlan? debugPlan;
  @visibleForTesting
  final String? debugBackupPath;
  @visibleForTesting
  final int? debugWritten;

  @override
  ConsumerState<MergeScreen> createState() => _MergeScreenState();
}

class _MergeScreenState extends ConsumerState<MergeScreen> {
  final NoticeController _notice = NoticeController();

  String _fileName = '';
  bool _reading = false;
  bool _writing = false;
  SmartMergePlan? _plan;
  String _backupPath = '';
  String? _error;
  int _filled = 0;
  int _raised = 0;
  int _marked = 0;
  int _written = 0;
  int _writingTotal = 0;
  int _writtenSoFar = 0;

  @override
  void initState() {
    super.initState();
    final plan = widget.debugPlan;
    if (plan != null) {
      _plan = plan;
      _fileName = 'drug-list.csv';
    }
    _backupPath = widget.debugBackupPath ?? '';
    _written = widget.debugWritten ?? 0;
  }

  @override
  void dispose() {
    _notice.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() {
      _error = null;
      _plan = null;
      _written = 0;
    });
    final picked = await openFile();
    if (picked == null) return;
    setState(() {
      _reading = true;
      _fileName = picked.name;
    });
    try {
      final items = await ref.read(storeProvider).allItems();
      SmartMergePlan plan;
      try {
        plan = await planMergeOffThread(picked.path, items);
      } catch (_) {
        // No second thread to be had: do it here rather than fail the read.
        final text = await File(picked.path).readAsString();
        plan = planSmartMerge(items, parseDrugList(text),
            strictness: MergeStrictness.strict);
      }
      if (!mounted) return;
      setState(() {
        _plan = plan;
        _reading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _reading = false;
        _error = 'مقدرتش أقرا الملف — ${plainError(error)}';
      });
    }
  }

  Future<void> _merge() async {
    final plan = _plan;
    if (plan == null || plan.fills.isEmpty && plan.refused.isEmpty) return;
    setState(() {
      _writing = true;
      _error = null;
      _writtenSoFar = 0;
      _writingTotal = 0;
    });
    final store = ref.read(storeProvider);
    try {
      // A copy first, always, and before a single field is written. It stays
      // on the phone with the day in its name.
      final path = await takeBackup(store);
      if (path == null) {
        throw StateError('مفيش مكان أكتب فيه النسخة');
      }
      final items = await store.allItems();
      final outcome = applySmartMerge(items, plan);
      _writingTotal = outcome.changed.length;
      var written = 0;
      for (final item in outcome.changed) {
        await store.upsertItem(item);
        written++;
        if (written % 200 == 0) {
          // Between batches the frame loop gets the phone back: the page keeps
          // drawing and the count keeps moving while the shelf is written.
          if (mounted) setState(() => _writtenSoFar = written);
          await Future<void>.delayed(Duration.zero);
        }
      }
      if (!mounted) return;
      setState(() {
        _writing = false;
        _backupPath = path;
        _written = written;
        _writtenSoFar = written;
        _filled = outcome.filledItems;
        _raised = outcome.pricesRaised;
        _marked = outcome.reviewMarked;
      });
      _notice.say('خلص الدمج — اتملى $written صنف');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _writing = false;
        _error = 'الدمج وقف — ${plainError(error)}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final plan = _plan;
    return SubPage(
      title: 'دمج ملف أدوية',
      subtitle: 'بيملى الفاضي بس · مفيش صنف بيتشال ولا بيتزاد',
      back: '/more',
      notice: NoticeLine(controller: _notice),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (_error != null) ...[
            ErrorCard(message: _error!),
            const SizedBox(height: 10),
          ],
          _card(palette, [
            Text('الملف بيتملى منه اللي فاضي عندك بس: المادة الفعالة، الشركة، '
                'الشكل، التصنيف، الاسم العربي. الأسعار والكميات والباركودات '
                'بتاعتك ما تتلمسش.',
                textDirection: TextDirection.rtl,
                style: TextStyle(fontSize: 12.5, height: 1.45, color: palette.muted)),
            const SizedBox(height: 12),
            SizedBox(
              height: 44,
              child: FilledButton.icon(
                onPressed: _reading || _writing ? null : _pick,
                icon: _reading
                    ? const SizedBox(
                        width: 16, height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.upload_file_rounded, size: 18),
                label: Text(_reading
                    ? 'بيحسب…'
                    : _fileName.isEmpty
                        ? 'اختار ملف الأدوية'
                        : _fileName,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ]),
          if (plan != null) ...[
            const SizedBox(height: 12),
            _card(palette, [
              _line(palette, 'صفوف في الملف', groupDigits(plan.rowsRead)),
              _line(palette, 'اتطابق بالباركود', groupDigits(plan.matchedByBarcode)),
              _line(palette, 'اتطابق بالاسم والتركيز', groupDigits(plan.matchedByName)),
              _line(palette, 'هيتعلّم «محتاج مراجعة»', groupDigits(plan.refused.length)),
              _line(palette, 'مش لاقي له مقابل', groupDigits(plan.unmatchedItems)),
              const Divider(height: 18),
              _line(palette, 'هيتملى كام صنف', groupDigits(plan.itemsTouched)),
              _line(palette, 'كام حقل فيهم', groupDigits(plan.fieldsFilled)),
              _line(palette, 'هيزيد سعره كام صنف', groupDigits(plan.priceHigher)),
              _line(palette, 'هيتضاف كام باركود', groupDigits(plan.barcodes.length)),
            ]),
          ],
          if (plan != null &&
              (plan.fills.isNotEmpty ||
                  plan.refused.isNotEmpty ||
                  plan.prices.isNotEmpty)) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 46,
              child: FilledButton.icon(
                onPressed: _writing || _written > 0 ? null : _merge,
                icon: _writing
                    ? const SizedBox(
                        width: 16, height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.merge_type_rounded, size: 18),
                label: Text(_writing
                    ? (_writingTotal > 0
                        ? 'بيكتب $_writtenSoFar / $_writingTotal'
                        : 'باخد نسخة…')
                    : 'ابدأ الدمج (بياخد نسخة الأول)'),
              ),
            ),
          ],
          if (_written > 0) ...[
            const SizedBox(height: 12),
            _card(palette, [
              Row(children: [
                Icon(Icons.check_circle_rounded, size: 18, color: palette.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                      'اتملى ${groupDigits(_filled)} صنف · '
                      'اتغيّر سعر ${groupDigits(_raised)} · '
                      'اتعلّم ${groupDigits(_marked)} للمراجعة',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                ),
              ]),
              const SizedBox(height: 8),
              Text('النسخة الاحتياطية:',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontSize: 11.5, color: palette.muted)),
              const SizedBox(height: 2),
              SelectableText(_backupPath,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontSize: 11, color: palette.ink)),
            ]),
          ],
        ],
      ),
    );
  }

  Widget _card(Palette palette, List<Widget> children) => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: palette.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );

  Widget _line(Palette palette, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          // The label hugs the right edge and the number the left, so a long
          // label and its number never run into each other.
          textDirection: TextDirection.rtl,
          children: [
            Expanded(
              child: Text(label,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontSize: 12.5, color: palette.muted)),
            ),
            const SizedBox(width: 14),
            Text(value,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: palette.ink)),
          ],
        ),
      );
}
