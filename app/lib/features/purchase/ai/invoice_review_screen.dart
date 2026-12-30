import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../../data/arabic_counts.dart';
import '../../../data/error_text.dart';
import '../../../data/expiry_text.dart';
import '../../../data/providers.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/common.dart';

/// The invoice as it was read, before anything is written.
///
/// Every line the reading was sure of is tied to one of his items and priced
/// from the catalogue. Every line it was not sure of says «مش متأكد — اختار»,
/// stays out of the total, and keeps the save button closed until he picks.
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

  @override
  void initState() {
    super.initState();
    _loadVendors();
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
    if (!_draft.canSave || _saving) return;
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
    final matched = lines.where((l) => l.isResolved).length;
    return Scaffold(
      backgroundColor: palette.app,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('مراجعة الفاتورة',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: palette.ink)),
                      ),
                      IconButton(
                        tooltip: 'إلغاء',
                        icon: Icon(Icons.close_rounded,
                            size: 20, color: palette.muted),
                        onPressed: () => Navigator.of(context).pop(false),
                      ),
                    ],
                  ),
                  Text(
                    '${kLines.of(lines.length)} · $matched متطابق · '
                    '${_draft.unresolved} محتاج اختيارك',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 11, color: palette.muted),
                  ),
                  const SizedBox(height: 10),
                  _VendorCard(
                    vendor: _vendor,
                    said: _draft.supplierSaid,
                    onChange: _pickVendor,
                  ),
                  const SizedBox(height: 10),
                  _TableHeader(),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                itemCount: lines.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: palette.line),
                itemBuilder: (context, index) {
                  final line = lines[index];
                  if (!line.isResolved) {
                    return _UnsureLine(
                      line: line,
                      onPick: () => _pickItem(line),
                    );
                  }
                  return _ResolvedLine(line: line);
                },
              ),
            ),
            _Footer(
              total: _draft.total,
              unresolved: _draft.unresolved,
              error: _error,
              saving: _saving,
              canSave: _draft.canSave && _vendor != null,
              onSave: _save,
            ),
          ],
        ),
      ),
    );
  }
}

const Counted kLines = Counted(one: 'سطر', two: 'سطرين', many: 'سطور');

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

class _ResolvedLine extends StatelessWidget {
  const _ResolvedLine({required this.line});

  final DraftLine line;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final by = line.candidates.isEmpty ? '' : line.candidates.first.by;
    final basis = switch (by) {
      'barcode' => 'اتطابق بالباركود',
      'name' => 'اتطابق بالاسم',
      'fuzzy' => 'اتطابق بالتشابه',
      _ => 'اتطابق',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(line.itemName.isEmpty ? line.said : line.itemName,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: palette.ink)),
                Text(
                    line.itemNameAr.isEmpty ? basis : '${line.itemNameAr} · $basis',
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 9.5, color: palette.muted)),
              ],
            ),
          ),
          SizedBox(
            width: 74,
            child: Text(line.lineTotal.grouped,
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: palette.ink,
                    fontFeatures: const [FontFeature.tabularFigures()])),
          ),
          SizedBox(
            width: 34,
            child: Text('${line.packs}',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 11.5, color: palette.muted)),
          ),
          SizedBox(
            width: 42,
            child: Text(
                line.discountBasisPoints == 0
                    ? '—'
                    : '${(line.discountBasisPoints / 100).toStringAsFixed(line.discountBasisPoints % 100 == 0 ? 0 : 1)}%',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 11.5, color: palette.muted)),
          ),
          SizedBox(
            width: 52,
            child: Text(
                line.expiry.isEmpty ? '—' : expiryLabel(line.expiry),
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 11.5, color: palette.muted)),
          ),
        ],
      ),
    );
  }
}

class _UnsureLine extends StatelessWidget {
  const _UnsureLine({required this.line, required this.onPick});

  final DraftLine line;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: palette.warm, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(line.said,
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: palette.ink)),
          const SizedBox(height: 2),
          Text('مش متأكد من السطر ده — اختار من كتالوجك',
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 10.5, color: palette.onWarm)),
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 148,
                height: 40,
                child: FilledButton(
                  onPressed: onPick,
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.warn,
                    foregroundColor: palette.onAccent,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: const Text('اختار الصنف',
                      style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ),
              const Spacer(),
              Text(
                [
                  if (line.packs > 0) kBoxes.of(line.packs),
                  if (line.discountBasisPoints > 0)
                    'خصم ${(line.discountBasisPoints / 100).toStringAsFixed(line.discountBasisPoints % 100 == 0 ? 0 : 1)}%',
                  if (line.expiry.isNotEmpty) 'صلاحية ${expiryLabel(line.expiry)}',
                ].join(' · '),
                style: TextStyle(fontSize: 10.5, color: palette.onWarm),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.total,
    required this.unresolved,
    required this.error,
    required this.saving,
    required this.canSave,
    required this.onSave,
  });

  final Money total;
  final int unresolved;
  final String? error;
  final bool saving;
  final bool canSave;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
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
              MoneyText(total, size: 17),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            unresolved == 0
                ? 'كل سطر متطابق ومحسوب'
                : '${kLines.of(unresolved)} مش داخل الإجمالي لحد ما تختاره',
            textAlign: TextAlign.right,
            style: TextStyle(
                fontSize: 10,
                color: unresolved == 0 ? palette.muted : palette.onWarm),
          ),
          if (error != null) ...[
            const SizedBox(height: 6),
            Text(error!,
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 11, color: palette.danger)),
          ],
          const SizedBox(height: 8),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: canSave && !saving ? onSave : null,
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                disabledBackgroundColor: palette.tonal,
                foregroundColor: palette.onAccent,
                disabledForegroundColor: palette.muted,
              ),
              child: Text(saving ? 'بيتحفظ…' : 'حفظ في المخزون',
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700)),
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
