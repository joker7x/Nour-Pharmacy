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
    _cursor = null;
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

  /// «تأكيد»: the line joins the invoice in one press. A line the reading was
  /// not sure of, but whose first candidate is close behind, is confirmed with
  /// that candidate — the screen showed him which item that is.
  void _confirm(DraftLine line) {
    var draft = _draft;
    var target = line;
    if (!target.isResolved && target.candidates.isNotEmpty) {
      draft = draft.resolveLine(target.id, target.candidates.first);
      for (final row in draft.lines) {
        if (row.id == target.id) target = row;
      }
    }
    if (!target.isResolved) {
      _pickItem(line);
      return;
    }
    _setDraft(draft.acceptLine(target.id));
  }

  void _remove(DraftLine line) {
    final next = _draft.removeLine(line.id);
    _setDraft(next);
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
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                children: [
                  for (final line in lines)
                    _ReviewRow(
                      line: line,
                      open: line.id == writing?.id,
                      onTap: () => setState(
                          () => _cursor = line.id == writing?.id ? null : line.id),
                      onConfirm: () => _confirm(line),
                      onChoose: () => _pickItem(line),
                      onEdited: (edited) =>
                          setState(() => _draft = _draft.withLine(edited)),
                      onRemove: () => _remove(line),
                    ),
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

/// A line the assistant has written and he has accepted, or one it has read
/// but not reached yet: the second is drawn lighter and says so.
/// One line of the invoice: the item, the numbers he needs, and one button.
/// A line the reading is sure of says «تأكيد» and is one press; a line it is
/// not sure of says «اختار» and opens his catalogue. Tapping the row itself
/// opens the four numbers in place, under the line, and never a second screen.
class _ReviewRow extends StatefulWidget {
  const _ReviewRow({
    required this.line,
    required this.open,
    required this.onTap,
    required this.onConfirm,
    required this.onChoose,
    required this.onEdited,
    required this.onRemove,
  });

  final DraftLine line;
  final bool open;
  final VoidCallback onTap;
  final VoidCallback onConfirm;
  final VoidCallback onChoose;
  final ValueChanged<DraftLine> onEdited;
  final VoidCallback onRemove;

  @override
  State<_ReviewRow> createState() => _ReviewRowState();
}

class _ReviewRowState extends State<_ReviewRow> {
  late final TextEditingController _packs =
      TextEditingController(text: '${widget.line.packs}');
  late final TextEditingController _price = TextEditingController(
      text: widget.line.publicPrice.isZero
          ? ''
          : (widget.line.publicPrice.piasters / 100).toStringAsFixed(2));
  late final TextEditingController _discount = TextEditingController(
      text: widget.line.discountBasisPoints == 0
          ? ''
          : (widget.line.discountBasisPoints / 100)
              .toStringAsFixed(widget.line.discountBasisPoints % 100 == 0 ? 0 : 1));
  late final TextEditingController _expiry =
      TextEditingController(text: widget.line.expiry);

  @override
  void dispose() {
    _packs.dispose();
    _price.dispose();
    _discount.dispose();
    _expiry.dispose();
    super.dispose();
  }

  void _commit() {
    final packs = int.tryParse(_packs.text.trim());
    final price = double.tryParse(_price.text.trim());
    final discount = double.tryParse(_discount.text.trim().replaceAll('%', ''));
    widget.onEdited(widget.line.copyWith(
      packs: packs == null || packs <= 0 ? widget.line.packs : packs,
      discountBasisPoints:
          discount == null ? 0 : (discount.clamp(0, 100) * 100).round(),
      expiry: _expiry.text.trim().isEmpty ? widget.line.expiry : _expiry.text.trim(),
      publicPrice: price == null || price <= 0
          ? null
          : Money((price * 100).round()),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final line = widget.line;
    final name = line.itemNameAr.isNotEmpty
        ? line.itemNameAr
        : (line.itemName.isNotEmpty
            ? line.itemName
            : (line.said.isEmpty ? 'سطر' : line.said));
    final sure = line.isResolved || line.candidates.isNotEmpty;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: widget.open ? palette.accent : palette.line,
            width: widget.open ? 1.6 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Row(
                children: [
                  if (!line.accepted)
                    SizedBox(
                      width: 78,
                      height: 34,
                      child: sure
                          ? FilledButton(
                              onPressed: widget.onConfirm,
                              style: FilledButton.styleFrom(
                                backgroundColor: palette.accent,
                                foregroundColor: palette.onAccent,
                                padding: EdgeInsets.zero,
                              ),
                              child: const Text('تأكيد',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700)),
                            )
                          : OutlinedButton(
                              onPressed: widget.onChoose,
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.zero,
                                foregroundColor: palette.ink,
                                side: BorderSide(color: palette.line),
                              ),
                              child: const Text('اختار',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700)),
                            ),
                    )
                  else
                    SizedBox(
                      width: 78,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle_rounded,
                              size: 15, color: palette.accent),
                          const SizedBox(width: 4),
                          Text('مكتوب',
                              style: TextStyle(
                                  fontSize: 10.5, color: palette.accent)),
                        ],
                      ),
                    ),
                  const SizedBox(width: 10),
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
                                color: line.accepted ? palette.ink : palette.muted)),
                        const SizedBox(height: 2),
                        Text(
                          _numbers(line),
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 10.5,
                              color: palette.muted,
                              fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (widget.open) _editor(palette, line),
        ],
      ),
    );
  }

  /// The numbers with their units, so a row reads without a header above it.
  String _numbers(DraftLine line) {
    final parts = <String>[];
    if (line.packs > 0) parts.add('${line.packs} علبة');
    if (line.accepted && line.isResolved) {
      parts.add('${line.lineTotal.grouped} ج.م');
    } else if (line.publicPrice.piasters > 0) {
      parts.add('سعر الجمهور ${line.publicPrice.grouped} ج.م');
    }
    if (line.discountBasisPoints > 0) parts.add(_percent(line.discountBasisPoints));
    if (line.expiry.isNotEmpty) parts.add(expiryLabel(line.expiry));
    if (parts.isEmpty) return 'مفيش أرقام لسه';
    return parts.join(' · ');
  }

  Widget _editor(Palette palette, DraftLine line) {
    Widget field(String label, TextEditingController controller, String hint) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label,
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 10, color: palette.muted)),
            const SizedBox(height: 3),
            SizedBox(
              height: 42,
              child: TextField(
                controller: controller,
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 13, color: palette.ink),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: hint,
                  hintStyle: TextStyle(fontSize: 11, color: palette.muted),
                  filled: true,
                  fillColor: palette.tint,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: palette.line),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (line.said.isNotEmpty)
            Text('من الفاتورة: «${line.said}»',
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10, color: palette.muted)),
          const SizedBox(height: 8),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Row(children: [
              field('العلب', _packs, ''),
              const SizedBox(width: 8),
              field('سعر الجمهور', _price, 'ج.م'),
            ]),
          ),
          const SizedBox(height: 8),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Row(children: [
              field('الخصم %', _discount, '0'),
              const SizedBox(width: 8),
              field('الصلاحية', _expiry, 'MM-YY'),
            ]),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              SizedBox(
                width: 78,
                height: 36,
                child: TextButton(
                  onPressed: widget.onRemove,
                  style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      foregroundColor: palette.danger),
                  child: const Text('شيل السطر', style: TextStyle(fontSize: 11)),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 96,
                height: 36,
                child: OutlinedButton(
                  onPressed: widget.onChoose,
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: palette.ink,
                    side: BorderSide(color: palette.line),
                  ),
                  child: const Text('صنف تاني',
                      style: TextStyle(fontSize: 11.5)),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 92,
                height: 36,
                child: FilledButton(
                  onPressed: () {
                    _commit();
                    widget.onConfirm();
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.onAccent,
                    padding: EdgeInsets.zero,
                  ),
                  child: const Text('تمام',
                      style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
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
