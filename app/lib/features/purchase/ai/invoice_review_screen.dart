import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../../data/ai/ai_invoice_client.dart';
import '../../../data/ai/voice_note.dart';
import '../../../data/arabic_counts.dart';
import '../../../data/error_text.dart';
import '../../../data/expiry_text.dart';
import '../../../data/providers.dart';
import '../../../data/sync/sync_engine.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/common.dart';

/// The invoice while it is being written.
///
/// The assistant writes one line at a time: the line it is writing sits in the
/// list in amber with «بيكتب دلوقتي», under it the bubble that says what it
/// understood, and under that the three things he says most — take the line
/// out, change the discount, move on. The total under the list counts only the
/// lines he has pressed «اكتب السطر» on, and says so.
///
/// Nothing here saves anything. The save is his, and it stays closed while a
/// line has no item behind it or is still being written.
class AiInvoiceReviewScreen extends ConsumerStatefulWidget {
  const AiInvoiceReviewScreen({super.key, required this.draft});

  final InvoiceDraft draft;

  @override
  ConsumerState<AiInvoiceReviewScreen> createState() =>
      _AiInvoiceReviewScreenState();
}

class _AiInvoiceReviewScreenState extends ConsumerState<AiInvoiceReviewScreen> {
  late InvoiceDraft _draft = widget.draft;
  List<Vendor> _vendors = const [];
  Vendor? _vendor;
  bool _saving = false;
  String? _error;

  /// The line the assistant is writing. It starts at the first line he has not
  /// accepted, and «السطر اللي بعده» moves it without accepting anything.
  String? _cursor;

  /// A voice note being recorded from the bar at the bottom.
  VoiceNote? _note;
  bool _listening = false;
  bool _hearing = false;

  @override
  void initState() {
    super.initState();
    _cursor = _draft.currentLine?.id;
    _loadVendors();
  }

  @override
  void dispose() {
    _note?.cancel();
    super.dispose();
  }

  Future<void> _loadVendors() async {
    final store = ref.read(storeProvider);
    final vendors = await store.vendors();
    if (!mounted) return;
    final match = _draft.vendorId.isEmpty
        ? null
        : vendors.where((v) => '${v.id}' == _draft.vendorId).firstOrNull;
    setState(() {
      _vendors = vendors;
      _vendor = match;
    });
  }

  DraftLine? get _writing {
    final id = _cursor;
    if (id == null) return null;
    for (final line in _draft.lines) {
      if (line.id == id) return line;
    }
    return null;
  }

  void _setDraft(InvoiceDraft next, {String? cursor}) {
    setState(() {
      _draft = next;
      _cursor = cursor ?? next.currentLine?.id;
    });
  }

  Future<void> _pickVendor() async {
    final picked = await showModalBottomSheet<Vendor>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => _VendorSheet(
        vendors: _vendors,
        currentId: _vendor == null ? null : '${_vendor!.id}',
        suggested: _draft.supplierSaid,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _vendor = picked;
      _draft = _draft.withVendor(id: '${picked.id}', name: picked.name);
    });
  }

  Future<void> _pickItem(DraftLine line) async {
    final picked = await showModalBottomSheet<DraftCandidate>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => _ItemPickerSheet(line: line),
    );
    if (picked == null || !mounted) return;
    setState(() => _draft = _draft.resolveLine(line.id, picked));
  }

  /// «اكتب السطر»: the line joins the invoice, and the next one is written.
  void _accept(DraftLine line) {
    if (!line.isResolved) {
      _pickItem(line);
      return;
    }
    final next = _draft.acceptLine(line.id);
    _setDraft(next);
  }

  /// «السطر اللي بعده»: move on without writing this one.
  void _next() {
    final lines = _draft.lines;
    final at = lines.indexWhere((line) => line.id == _cursor);
    for (var i = at + 1; i < lines.length; i++) {
      if (!lines[i].accepted) {
        setState(() => _cursor = lines[i].id);
        return;
      }
    }
    for (var i = 0; i < at; i++) {
      if (!lines[i].accepted) {
        setState(() => _cursor = lines[i].id);
        return;
      }
    }
  }

  void _remove(DraftLine line) {
    final next = _draft.removeLine(line.id);
    _setDraft(next);
  }

  Future<void> _edit(DraftLine line, {bool discountOnly = false}) async {
    final edited = await showModalBottomSheet<DraftLine>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => _LineEditSheet(line: line, discountOnly: discountOnly),
    );
    if (edited == null || !mounted) return;
    setState(() => _draft = _draft.withLine(edited));
  }

  /// The bar at the bottom: he says the line, the assistant writes it.
  Future<void> _talk() async {
    if (_listening) {
      final note = _note;
      _note = null;
      setState(() {
        _listening = false;
        _hearing = true;
      });
      final bytes = await note?.stop();
      if (bytes == null) {
        if (!mounted) return;
        setState(() {
          _hearing = false;
          _error = 'مسمعتش حاجة — جرّب تاني.';
        });
        return;
      }
      await _readVoice(bytes);
      return;
    }
    final note = await VoiceNote.start();
    if (note == null) {
      if (!mounted) return;
      setState(() => _error = 'التسجيل محتاج إذن المايك من إعدادات الموبايل.');
      return;
    }
    setState(() {
      _note = note;
      _listening = true;
      _error = null;
    });
  }

  Future<void> _readVoice(List<int> bytes) async {
    final store = ref.read(storeProvider);
    final token = await store.syncValue(SyncEngine.tokenKey);
    if (!mounted) return;
    if (token == null || token.isEmpty) {
      setState(() {
        _hearing = false;
        _error = 'الجهاز مش مربوط بالسيرفر. اربط الجهاز من الإعدادات.';
      });
      return;
    }
    final reading =
        await ref.read(aiInvoiceClientProvider).readVoice(token: token, bytes: bytes);
    if (!mounted) return;
    switch (reading) {
      case InvoiceRead(:final draft):
        if (draft.lines.isEmpty) {
          setState(() {
            _hearing = false;
            _error = 'مفهمتش سطر من الكلام — قوله تاني.';
          });
          return;
        }
        final next = _draft.appendLines(
          draft.lines,
          idPrefix: 'said-${DateTime.now().millisecondsSinceEpoch}',
        );
        _setDraft(next, cursor: 'said-${DateTime.now().millisecondsSinceEpoch}-0');
        setState(() {
          _hearing = false;
          if (_vendor == null && draft.vendorId.isNotEmpty) {
            _draft = _draft.withVendor(
                id: draft.vendorId, name: draft.vendorName);
          }
        });
      case InvoiceFailed(:final message):
        setState(() {
          _hearing = false;
          _error = message;
        });
    }
  }

  /// `06-28` is what the label prints; the store keeps the first of the month.
  static String _expiryDate(String monthYear) {
    final parts = monthYear.split('-');
    if (parts.length != 2) return '';
    final month = int.tryParse(parts[0]);
    final year = int.tryParse(parts[1]);
    if (month == null || year == null) return '';
    return '20${year.toString().padLeft(2, '0')}-${month.toString().padLeft(2, '0')}-01';
  }

  Future<void> _save() async {
    final vendor = _vendor;
    if (vendor == null) {
      setState(() => _error = 'اختار المورد الأول.');
      return;
    }
    if (!_draft.canSaveAll || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final store = ref.read(storeProvider);
    final lines = <PurchaseLineDraft>[];
    for (final line in _draft.lines) {
      final itemId = int.tryParse(line.itemId);
      final item = itemId == null ? null : await store.itemById(itemId);
      if (item == null) {
        if (!mounted) return;
        setState(() {
          _saving = false;
          _error = 'الصنف «${line.itemName}» مش موجود في الكتالوج دلوقتي. اختار بديله.';
        });
        return;
      }
      lines.add(PurchaseLineDraft(
        item: item,
        packs: line.packs,
        // The line's money is built on سعر الجمهور, exactly like a line he
        // typed himself: the percent comes off that price once.
        salesPrice: line.publicPrice.isZero ? item.salesPrice : line.publicPrice,
        costPrice: line.publicPrice.isZero ? item.salesPrice : line.publicPrice,
        discount: line.discountBasisPoints == 0
            ? null
            : LineDiscount(
                cents: line.discountBasisPoints,
                isPercent: true,
                perBox: true,
              ),
        expiryDate: _expiryDate(line.expiry),
      ));
    }
    try {
      await ref.read(savePurchaseProvider)(PurchaseRequest(
            invoiceId: UlidGenerator().next(),
            vendor: vendor,
            invoiceCode: '-',
            at: DateTime.now(),
            lines: lines,
          ));
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'ماحصلش الحفظ — ${plainError(error)}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final lines = _draft.lines;
    final writing = _writing;
    return Scaffold(
      backgroundColor: palette.app,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'إلغاء',
                    icon: Icon(Icons.close_rounded,
                        size: 20, color: palette.muted),
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('فاتورة مشتريات',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: palette.ink,
                                letterSpacing: -0.6)),
                        Text('مسودة · مش متعتمدة لحد ما توافق',
                            textAlign: TextAlign.right,
                            style:
                                TextStyle(fontSize: 11, color: palette.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: _VendorCard(
                vendor: _vendor,
                said: _draft.supplierSaid,
                onChange: _pickVendor,
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: _TableHeader(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                children: [
                  for (final line in lines) ...[
                    if (writing != null && line.id == writing.id)
                      _WritingLine(line: line, onPick: () => _pickItem(line))
                    else
                      _WrittenLine(
                        line: line,
                        dim: !line.accepted,
                        onTap: () => setState(() => _cursor = line.id),
                        onPick: () => _pickItem(line),
                      ),
                    if (writing != null && line.id == writing.id) ...[
                      _AssistantBubble(
                        line: line,
                        onWrite: () => _accept(line),
                        onEdit: () => _edit(line),
                      ),
                      _QuickChips(
                        onRemove: () => _remove(line),
                        onDiscount: () => _edit(line, discountOnly: true),
                        onNext: _next,
                      ),
                      const SizedBox(height: 6),
                    ],
                  ],
                ],
              ),
            ),
            _TotalStrip(
              total: _draft.acceptedTotal,
              written: _draft.writtenCount,
              awaiting: _draft.awaiting,
              error: _error,
            ),
            if (_draft.canSaveAll)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: SizedBox(
                  height: 50,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.accent,
                      foregroundColor: palette.onAccent,
                    ),
                    child: Text(_saving ? 'بيتحفظ…' : 'حفظ في المخزون',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            _AssistantBar(
              listening: _listening,
              hearing: _hearing,
              onTap: _talk,
            ),
          ],
        ),
      ),
    );
  }
}

const Counted kLines = Counted(one: 'سطر', two: 'سطرين', many: 'سطور');

String _percent(int basisPoints) =>
    '${(basisPoints / 100).toStringAsFixed(basisPoints % 100 == 0 ? 0 : 1)}%';

class _VendorCard extends StatelessWidget {
  const _VendorCard({
    required this.vendor,
    required this.said,
    required this.onChange,
  });

  final Vendor? vendor;
  final String said;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.line)),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('المورد',
                  style: TextStyle(fontSize: 9.5, color: palette.muted)),
              Text(vendor?.name ?? 'مش محدد',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: vendor == null ? palette.danger : palette.ink)),
            ],
          ),
          const Spacer(),
          if (vendor == null && said.isNotEmpty)
            Flexible(
              child: Text('الفاتورة مكتوب فيها: $said',
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10, color: palette.muted)),
            ),
          SizedBox(
            width: 62,
            height: 34,
            child: TextButton(
              onPressed: onChange,
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: Text('تغيير',
                  style: TextStyle(fontSize: 12, color: palette.accent)),
            ),
          ),
        ],
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final style = TextStyle(fontSize: 9, color: palette.muted);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        children: [
          Expanded(child: Text('الصنف', textAlign: TextAlign.right, style: style)),
          SizedBox(
              width: 74,
              child: Text('سعر', textAlign: TextAlign.right, style: style)),
          SizedBox(
              width: 34,
              child: Text('علب', textAlign: TextAlign.right, style: style)),
          SizedBox(
              width: 42,
              child: Text('خصم', textAlign: TextAlign.right, style: style)),
          SizedBox(
              width: 52,
              child: Text('صلاحية', textAlign: TextAlign.right, style: style)),
        ],
      ),
    );
  }
}

/// The numbers of one line, in the invoice's own column order.
class _LineNumbers extends StatelessWidget {
  const _LineNumbers({
    required this.line,
    this.onDark = false,
    this.showPrice = true,
  });

  final DraftLine line;
  final bool onDark;

  /// A line he has not written yet has no number: the money on this screen is
  /// only ever money that is in the total under it.
  final bool showPrice;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final number = TextStyle(
        fontSize: 11.5,
        color: onDark ? palette.onWarm : palette.muted,
        fontFeatures: const [FontFeature.tabularFigures()]);
    final price = TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: palette.ink,
        fontFeatures: const [FontFeature.tabularFigures()]);
    return Row(
      children: [
        SizedBox(
          width: 74,
          child: Text(
              showPrice && line.isResolved ? line.lineTotal.grouped : '—',
              textAlign: TextAlign.right,
              style: price),
        ),
        SizedBox(
            width: 34,
            child: Text('${line.packs}', textAlign: TextAlign.right, style: number)),
        SizedBox(
            width: 42,
            child: Text(
                line.discountBasisPoints == 0
                    ? '—'
                    : _percent(line.discountBasisPoints),
                textAlign: TextAlign.right,
                style: number)),
        SizedBox(
            width: 52,
            child: Text(line.expiry.isEmpty ? '—' : expiryLabel(line.expiry),
                textAlign: TextAlign.right, style: number)),
      ],
    );
  }
}

/// A line the assistant has written and he has accepted, or one it has read
/// but not reached yet: the second is drawn lighter and says so.
class _WrittenLine extends StatelessWidget {
  const _WrittenLine({
    required this.line,
    required this.dim,
    required this.onTap,
    required this.onPick,
  });

  final DraftLine line;
  final bool dim;
  final VoidCallback onTap;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: palette.line))),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                      line.itemNameAr.isNotEmpty
                          ? line.itemNameAr
                          : (line.itemName.isEmpty
                              ? (line.said.isEmpty ? 'سطر' : line.said)
                              : line.itemName),
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: dim ? palette.muted : palette.ink)),
                  if (!line.isResolved)
                    Text('مش متأكد من السطر ده — اختار من كتالوجك',
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 9.5, color: palette.warn))
                  else if (dim)
                    Text('لسه مش مكتوب — دوس عليه تكتبه',
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 9.5, color: palette.muted)),
                ],
              ),
            ),
            if (!line.isResolved && !line.accepted) ...[
              const SizedBox(width: 8),
              SizedBox(
                width: 74,
                height: 32,
                child: FilledButton(
                  onPressed: onPick,
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.warn,
                    foregroundColor: palette.onAccent,
                    padding: EdgeInsets.zero,
                  ),
                  child: const Text('اختار',
                      style: TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
            _LineNumbers(line: line, showPrice: line.accepted),
          ],
        ),
      ),
    );
  }
}

/// The line being written: amber, with the chip that says so.
class _WritingLine extends StatelessWidget {
  const _WritingLine({required this.line, required this.onPick});

  final DraftLine line;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final by = line.candidates.isEmpty ? '' : line.candidates.first.by;
    final basis = switch (by) {
      'barcode' => 'انطبق بالباركود',
      'name' => 'انطبق بالاسم',
      'fuzzy' => 'انطبق بالتشابه',
      _ => line.isResolved ? 'الصنف متأكد' : 'مش متأكد من السطر ده',
    };
    final title = line.itemNameAr.isNotEmpty
        ? line.itemNameAr
        : (line.itemName.isNotEmpty
            ? line.itemName
            : (line.said.isEmpty ? 'سطر جديد' : line.said));
    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 2),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: palette.warm,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.warn.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: palette.warn,
                    borderRadius: BorderRadius.circular(20)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome_rounded,
                        size: 11, color: palette.onAccent),
                    const SizedBox(width: 4),
                    Text('بيكتب دلوقتي',
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: palette.onAccent)),
                  ],
                ),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 6),
          Text(title,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: palette.ink)),
          const SizedBox(height: 2),
          Row(
            children: [
              if (!line.isResolved)
                SizedBox(
                  width: 112,
                  height: 32,
                  child: FilledButton(
                    onPressed: onPick,
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.warn,
                      foregroundColor: palette.onAccent,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: const Text('اختار الصنف',
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                ),
              const Spacer(),
              Flexible(
                child: Text(
                  [
                    basis,
                    if (line.isResolved && !line.publicPrice.isZero)
                      'سعر الجمهور ${line.publicPrice.grouped}',
                  ].join(' · '),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, color: palette.onWarm),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _LineNumbers(line: line, onDark: true),
        ],
      ),
    );
  }
}

/// What the assistant understood, in its own words, with the two buttons that
/// decide it: write the line, or change it.
class _AssistantBubble extends StatelessWidget {
  const _AssistantBubble({
    required this.line,
    required this.onWrite,
    required this.onEdit,
  });

  final DraftLine line;
  final VoidCallback onWrite;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final name = line.itemNameAr.isNotEmpty
        ? line.itemNameAr
        : (line.itemName.isNotEmpty
            ? line.itemName
            : (line.said.isEmpty ? 'سطر' : line.said));
    final facts = <String>[
      if (line.packs > 0) kBoxes.of(line.packs),
      if (line.discountBasisPoints > 0) 'خصم ${_percent(line.discountBasisPoints)}',
      if (line.expiry.isNotEmpty) 'صلاحية ${expiryLabel(line.expiry)}',
    ].join(' · ');
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
          color: palette.tint, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                    color: palette.accent, shape: BoxShape.circle),
                child: Icon(Icons.auto_awesome_rounded,
                    size: 15, color: palette.onAccent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('فهمت السطر كده:',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: palette.ink)),
                    const SizedBox(height: 4),
                    Text(
                      [
                        name,
                        if (line.barcode.isNotEmpty) 'باركود ${line.barcode}',
                      ].join(' · '),
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: 11, color: palette.muted),
                    ),
                    if (facts.isNotEmpty)
                      Text(facts,
                          textAlign: TextAlign.right,
                          style: TextStyle(fontSize: 11, color: palette.muted)),
                    if (line.isResolved && !line.publicPrice.isZero)
                      Text(
                        line.boxNet == line.publicPrice
                            ? 'سعر الجمهور ${line.publicPrice.grouped}'
                            : 'سعر الجمهور ${line.publicPrice.grouped} بعد الخصم ${line.boxNet.grouped}',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: 11, color: palette.muted),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: FilledButton(
                    onPressed: onWrite,
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.accent,
                      foregroundColor: palette.onAccent,
                    ),
                    child: const Text('اكتب السطر',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 84,
                height: 42,
                child: OutlinedButton(
                  onPressed: onEdit,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: palette.line),
                    foregroundColor: palette.ink,
                  ),
                  child: const Text('عدّل',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The three things he says about a line, one tap away.
class _QuickChips extends StatelessWidget {
  const _QuickChips({
    required this.onRemove,
    required this.onDiscount,
    required this.onNext,
  });

  final VoidCallback onRemove;
  final VoidCallback onDiscount;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    Widget chip(String label, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(left: 8, top: 8),
          child: Material(
            color: palette.surface,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: palette.line)),
                child: Text(label,
                    style: TextStyle(fontSize: 12, color: palette.ink)),
              ),
            ),
          ),
        );
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          chip('شيل السطر', onRemove),
          chip('غيّر الخصم', onDiscount),
          chip('السطر اللي بعده', onNext),
        ],
      ),
    );
  }
}

/// The number under the list: only what he has written, and a line that says
/// what is left out and why.
class _TotalStrip extends StatelessWidget {
  const _TotalStrip({
    required this.total,
    required this.written,
    required this.awaiting,
    required this.error,
  });

  final Money total;
  final int written;
  final int awaiting;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('الإجمالي',
                  style: TextStyle(fontSize: 11, color: palette.muted)),
              const Spacer(),
              MoneyText(total, size: 18),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            written == 0
                ? 'مفيش سطر مكتوب لسه — السطر اللي بيكتب مش داخل الإجمالي'
                : awaiting == 0
                    ? '${kLines.of(written)} مكتوبة، وكلها داخلة الإجمالي'
                    : '${kLines.of(written)} مكتوبة، والسطر اللي بيكتب مش داخل الإجمالي',
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 10, color: palette.muted),
          ),
          if (error != null) ...[
            const SizedBox(height: 4),
            Text(error!,
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 11, color: palette.danger)),
          ],
        ],
      ),
    );
  }
}

/// The bar that stays at the bottom of the invoice: he says the line, the
/// assistant writes it.
class _AssistantBar extends StatelessWidget {
  const _AssistantBar({
    required this.listening,
    required this.hearing,
    required this.onTap,
  });

  final bool listening;
  final bool hearing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final hint = listening
        ? 'بتسمع… دوس لما تخلص'
        : hearing
            ? 'بيفهم اللي قلته…'
            : 'قول كلمة والخصم والصلاحية…';
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        color: palette.app,
        border: Border(top: BorderSide(color: palette.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.centerRight,
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: listening ? palette.warn : palette.line),
              ),
              child: Text(hint,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontSize: 12,
                      color: listening ? palette.ink : palette.muted)),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 48,
            height: 48,
            child: FilledButton(
              onPressed: hearing ? null : onTap,
              style: FilledButton.styleFrom(
                shape: const CircleBorder(),
                padding: EdgeInsets.zero,
                backgroundColor: listening ? palette.warn : palette.accent,
                foregroundColor: palette.onAccent,
              ),
              child: Icon(
                  listening ? Icons.stop_rounded : Icons.mic_rounded,
                  size: 22),
            ),
          ),
        ],
      ),
    );
  }
}

/// Boxes, the percent and the label's month, changed by hand when the reading
/// got one of them wrong.
class _LineEditSheet extends StatefulWidget {
  const _LineEditSheet({required this.line, this.discountOnly = false});

  final DraftLine line;
  final bool discountOnly;

  @override
  State<_LineEditSheet> createState() => _LineEditSheetState();
}

class _LineEditSheetState extends State<_LineEditSheet> {
  late final TextEditingController _packs =
      TextEditingController(text: '${widget.line.packs}');
  late final TextEditingController _discount = TextEditingController(
      text: widget.line.discountBasisPoints == 0
          ? ''
          : (widget.line.discountBasisPoints / 100)
              .toStringAsFixed(widget.line.discountBasisPoints % 100 == 0 ? 0 : 1));
  late final TextEditingController _expiry =
      TextEditingController(text: widget.line.expiry);
  late final TextEditingController _price = TextEditingController(
      text: widget.line.publicPrice.isZero
          ? ''
          : (widget.line.publicPrice.piasters / 100).toStringAsFixed(2));

  @override
  void dispose() {
    _packs.dispose();
    _discount.dispose();
    _expiry.dispose();
    _price.dispose();
    super.dispose();
  }

  void _done() {
    final packs = int.tryParse(_packs.text.trim());
    final discount = double.tryParse(_discount.text.trim().replaceAll('%', ''));
    final price = double.tryParse(_price.text.trim());
    Navigator.of(context).pop(widget.line.copyWith(
      packs: packs == null || packs <= 0 ? widget.line.packs : packs,
      discountBasisPoints:
          discount == null ? 0 : (discount.clamp(0, 100) * 100).round(),
      expiry: _expiry.text.trim().isEmpty
          ? widget.line.expiry
          : _expiry.text.trim(),
      publicPrice:
          price == null || price <= 0 ? null : Money((price * 100).round()),
    ));
  }

  Widget _field(String label, TextEditingController controller,
      {String? hint, TextInputType? keyboard}) {
    final palette = kPalette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label,
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 10.5, color: palette.muted)),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            keyboardType: keyboard,
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 13, color: palette.ink),
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              hintStyle: TextStyle(fontSize: 12, color: palette.muted),
              filled: true,
              fillColor: palette.tint,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: palette.line),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('عدّل السطر',
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: palette.ink)),
            Text(
                widget.line.itemNameAr.isNotEmpty
                    ? widget.line.itemNameAr
                    : (widget.line.itemName.isNotEmpty
                        ? widget.line.itemName
                        : widget.line.said),
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: palette.muted)),
            const SizedBox(height: 12),
            if (!widget.discountOnly) ...[
              _field('عدد العلب', _packs, keyboard: TextInputType.number),
              _field('سعر الجمهور للعلبة', _price,
                  hint: 'زي ما هو في الكتالوج',
                  keyboard: const TextInputType.numberWithOptions(decimal: true)),
              _field('الصلاحية', _expiry,
                  hint: 'MM-YY مثال 06-28', keyboard: TextInputType.text),
            ],
            _field('الخصم %', _discount,
                hint: 'فاضي يعني مفيش خصم',
                keyboard: const TextInputType.numberWithOptions(decimal: true)),
            const SizedBox(height: 4),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: _done,
                style: FilledButton.styleFrom(
                  backgroundColor: palette.accent,
                  foregroundColor: palette.onAccent,
                ),
                child: const Text('تمام',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemPickerSheet extends ConsumerStatefulWidget {
  const _ItemPickerSheet({required this.line});

  final DraftLine line;

  @override
  ConsumerState<_ItemPickerSheet> createState() => _ItemPickerSheetState();
}

class _ItemPickerSheetState extends ConsumerState<_ItemPickerSheet> {
  final TextEditingController _query = TextEditingController();
  List<Item> _found = const [];

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search(String text) async {
    if (text.trim().isEmpty) {
      setState(() => _found = const []);
      return;
    }
    final items = await ref.read(storeProvider).searchItems(text, limit: 8);
    if (!mounted) return;
    setState(() => _found = items);
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final candidates = widget.line.candidates;
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.78,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: palette.line,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('اختار الصنف',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                  Text(
                    candidates.isEmpty
                        ? '«${widget.line.said}» — دور بنفسك في الكتالوج'
                        : '«${widget.line.said}» — ${kLines.of(candidates.length)} قريبين',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 10.5, color: palette.muted),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _query,
                    onChanged: _search,
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 13, color: palette.ink),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'دوّر بالاسم أو الباركود…',
                      hintStyle:
                          TextStyle(fontSize: 12, color: palette.muted),
                      prefixIcon:
                          Icon(Icons.search_rounded, color: palette.muted),
                      filled: true,
                      fillColor: palette.tint,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: palette.line),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  for (final item in _found)
                    _PickerRow(
                      name: item.name,
                      subtitle: [
                        if (item.nameAr != null && item.nameAr!.isNotEmpty)
                          item.nameAr!,
                        if (item.barcode != null) 'باركود ${item.barcode}',
                      ].join(' · '),
                      price: item.salesPrice,
                      reason: '',
                      onTap: () => Navigator.of(context).pop(DraftCandidate(
                        itemId: '${item.id}',
                        name: item.name,
                        nameAr: item.nameAr ?? '',
                        cost: item.costPrice,
                        sales: item.salesPrice,
                        parts: item.parts,
                      )),
                    ),
                  if (_found.isEmpty)
                    for (final candidate in candidates)
                      _PickerRow(
                        name: candidate.nameAr.isEmpty
                            ? candidate.name
                            : candidate.nameAr,
                        subtitle: candidate.name,
                        price: candidate.sales.isZero
                            ? candidate.cost
                            : candidate.sales,
                        reason: switch (candidate.by) {
                          'barcode' => 'نفس الباركود',
                          'name' => 'مطابق للاسم',
                          _ => 'تشابه ${(candidate.score * 100).round()}%',
                        },
                        onTap: () => Navigator.of(context).pop(candidate),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.name,
    required this.subtitle,
    required this.price,
    required this.reason,
    required this.onTap,
  });

  final String name;
  final String subtitle;
  final Money price;
  final String reason;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.line)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(name,
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: palette.ink)),
                      if (subtitle.isNotEmpty)
                        Text(subtitle,
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 10, color: palette.muted)),
                      if (reason.isNotEmpty)
                        Text(reason,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                                fontSize: 9.5, color: palette.muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                MoneyText(price, size: 13),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VendorSheet extends StatefulWidget {
  const _VendorSheet({
    required this.vendors,
    required this.currentId,
    required this.suggested,
  });

  final List<Vendor> vendors;
  final String? currentId;
  final String suggested;

  @override
  State<_VendorSheet> createState() => _VendorSheetState();
}

class _VendorSheetState extends State<_VendorSheet> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final query = _query.text.trim();
    final shown = query.isEmpty
        ? widget.vendors
        : widget.vendors
            .where((v) =>
                v.name.contains(query) ||
                v.shortname.contains(query))
            .toList(growable: false);
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.7,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: palette.line, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('المورد',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: palette.ink)),
                if (widget.suggested.isNotEmpty)
                  Text('الفاتورة مكتوب فيها: ${widget.suggested}',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: 10.5, color: palette.muted)),
                const SizedBox(height: 8),
                TextField(
                  controller: _query,
                  onChanged: (_) => setState(() {}),
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 13, color: palette.ink),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'دوّر على المورد…',
                    hintStyle: TextStyle(fontSize: 12, color: palette.muted),
                    prefixIcon:
                        Icon(Icons.search_rounded, color: palette.muted),
                    filled: true,
                    fillColor: palette.tint,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: palette.line),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: shown.length,
              separatorBuilder: (_, __) =>
                  Divider(height: 1, color: palette.line),
              itemBuilder: (context, i) {
                final vendor = shown[i];
                final current = '${vendor.id}' == widget.currentId;
                return ListTile(
                  onTap: () => Navigator.of(context).pop(vendor),
                  title: Text(vendor.name,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                          color: palette.ink)),
                  trailing: current
                      ? Icon(Icons.check_rounded,
                          size: 18, color: palette.accent)
                      : null,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
