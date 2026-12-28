import 'dart:convert';

import 'package:flutter/material.dart';

import '../../data/error_text.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/barcode_sheet.dart';
import '../../widgets/common.dart';
import '../../widgets/notice.dart';
import '../../widgets/sub_page.dart';

/// 08 — إضافة صنف / تعديل صنف: one page for a new item on the shelf and for
/// changing one that is already there. Every field is a row; tapping a row
/// opens the keypad for that field only, so nothing is typed into the wrong
/// box.
class ItemEditScreen extends ConsumerStatefulWidget {
  const ItemEditScreen({super.key, this.item});

  /// Null means a new item.
  final Item? item;

  @override
  ConsumerState<ItemEditScreen> createState() => _ItemEditScreenState();
}

class _ItemEditScreenState extends ConsumerState<ItemEditScreen> {
  late final TextEditingController _code;
  late final TextEditingController _name;
  late final TextEditingController _commercial;
  late final TextEditingController _category;
  late final TextEditingController _parts;
  late final TextEditingController _sales;
  late final TextEditingController _cost;
  late final TextEditingController _limit;
  late final TextEditingController _expiry;
  late final TextEditingController _stock;

  /// Every barcode the box carries. The first is the one the item prints; the
  /// rest resolve to the same item on a scan. A code may belong to one item
  /// only, so a code already on another item is refused here, by name.
  late final List<String> _barcodes;
  late final TextEditingController _newBarcode;
  bool _saving = false;

  /// What is missing, said on the page next to the button that refused. A
  /// toast that has already gone is how a form looks like it does nothing.
  String? _error;

  bool get _isNew => widget.item == null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _code = TextEditingController(text: item?.itemCode ?? '');
    _name = TextEditingController(text: item?.name ?? '');
    _commercial = TextEditingController(text: item?.commercialName ?? '');
    _category = TextEditingController(text: item?.category ?? '');
    _parts = TextEditingController(text: '${item?.parts ?? 1}');
    _sales = TextEditingController(text: item?.salesPrice.plain ?? '');
    _cost = TextEditingController(text: item?.costPrice.plain ?? '');
    _limit = TextEditingController(text: '${item?.minStockAlert ?? 10}');
    _expiry = TextEditingController(text: _monthYear(item?.expiryDate ?? ''));
    _stock = TextEditingController(text: '0');
    final codes = <String>[];
    for (final code in item?.barcodes ?? const <String>[]) {
      final trimmed = code.trim();
      if (trimmed.isNotEmpty && !codes.contains(trimmed)) codes.add(trimmed);
    }
    final own = (item?.itemCode ?? '').trim();
    if (own.isNotEmpty && !codes.contains(own)) codes.insert(0, own);
    _barcodes = codes;
    _newBarcode = TextEditingController();
  }

  /// Adds a barcode to this item, unless another item already answers to it.
  Future<void> _addBarcode() async {
    final palette = kPalette;
    final code = _newBarcode.text.trim();
    if (code.isEmpty) return;
    if (_barcodes.contains(code)) {
      _refuse('الباركود ده على الصنف ده بالفعل', palette);
      return;
    }
    final owner = await _ownerOf(code);
    if (owner != null) {
      _refuse(_takenMessage(owner, code), palette);
      return;
    }
    if (!mounted) return;
    setState(() {
      _barcodes.add(code);
      _newBarcode.clear();
      _error = null;
    });
  }

  /// The other item that already answers to [code], if there is one.
  Future<Item?> _ownerOf(String code) async {
    final mine = widget.item?.id;
    final all = await ref.read(storeProvider).allItems();
    for (final item in all) {
      if (item.id == mine) continue;
      if (item.itemCode.trim() == code ||
          item.barcode == code ||
          item.barcodes.contains(code)) {
        return item;
      }
    }
    return null;
  }

  String _takenMessage(Item owner, String code) =>
      'الباركود $code مسجّل على «${owner.name}» (كود ${owner.itemCode}) — '
      'احذفه من الصنف التاني الأول، وبعدين ضيفه هنا';

  final NoticeController _notice = NoticeController();

  @override
  void dispose() {
    _notice.dispose();
    for (final controller in [
      _code,
      _name,
      _commercial,
      _category,
      _parts,
      _sales,
      _cost,
      _limit,
      _expiry,
      _stock,
      _newBarcode,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _scan() async {
    final code = await scanBarcode(context);
    if (code == null || !mounted) return;
    setState(() => _code.text = code);
  }

  Future<void> _editField(
    String title,
    String hint,
    TextEditingController controller, {
    bool numeric = false,
    bool decimal = false,
    bool monthYear = false,
  }) async {
    final palette = kPalette;
    final value = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) {
        final field = TextEditingController(text: controller.text);
        field.selection =
            TextSelection(baseOffset: 0, extentOffset: field.text.length);
        return Padding(
          padding: EdgeInsets.fromLTRB(
              18, 16, 18, 18 + MediaQuery.of(sheetContext).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: palette.ink)),
              const SizedBox(height: 4),
              Text(hint,
                  style: TextStyle(fontSize: 12, color: palette.muted)),
              const SizedBox(height: 12),
              TextField(
                controller: field,
                autofocus: true,
                textDirection: TextDirection.rtl,
                keyboardType: numeric
                    ? (decimal
                        ? const TextInputType.numberWithOptions(decimal: true)
                        : TextInputType.number)
                    : (monthYear
                        ? const TextInputType.numberWithOptions()
                        : TextInputType.text),
                inputFormatters: numeric
                    ? [
                        FilteringTextInputFormatter.allow(
                            decimal ? RegExp(r'[0-9.]') : RegExp(r'[0-9]')),
                      ]
                    : (monthYear
                        ? [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9/]')),
                          ]
                        : null),
                onSubmitted: (text) => Navigator.of(sheetContext).pop(text),
                style: TextStyle(fontSize: 16, color: palette.ink),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: Sizes.button,
                child: FilledButton(
                  onPressed: () =>
                      Navigator.of(sheetContext).pop(field.text.trim()),
                  child: const Text('تم'),
                ),
              ),
            ],
          ),
        );
      },
    );
    if (value == null || !mounted) return;
    setState(() => controller.text = value);
  }

  Future<void> _save() async {
    final palette = kPalette;
    final name = _name.text.trim();
    if (name.isEmpty) {
      _refuse('اكتب اسم الصنف', palette);
      return;
    }
    final sales = Money.tryParse(_sales.text.trim());
    final cost = Money.tryParse(_cost.text.trim());
    if (sales == null || cost == null) {
      _refuse('اكتب سعر الجمهور وسعر الصيدلي بالأرقام', palette);
      return;
    }
    final parts = int.tryParse(_parts.text.trim()) ?? 0;
    if (parts < 1) {
      _refuse('عدد الشرائط لازم يكون ١ أو أكتر', palette);
      return;
    }
    final limit = int.tryParse(_limit.text.trim()) ?? 0;
    final expiry = _isoMonth(_expiry.text.trim());
    if (expiry == null) {
      _refuse('الصلاحية بالشكل 09/2027', palette);
      return;
    }
    final opening = int.tryParse(_stock.text.trim()) ?? 0;
    if (opening < 0) {
      _refuse('الرصيد ما ينفعش يكون بالسالب', palette);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _write(
        palette,
        name: name,
        sales: sales,
        cost: cost,
        parts: parts,
        limit: limit,
        expiry: expiry,
        opening: opening,
      );
    } catch (error) {
      // A save that fails for a reason that is not his typing - a locked
      // database, a full disk - used to leave the button spinning forever with
      // nothing said, and he read that as «الحفظ مش بيحصل» and backed out to
      // the old values. It says what happened now, and the form stays his.
      if (!mounted) return;
      setState(() => _saving = false);
      _refuse('مقدرتش أحفظ — ${plainError(error)}', palette);
    }
  }

  Future<void> _write(
    Palette palette, {
    required String name,
    required Money sales,
    required Money cost,
    required int parts,
    required int limit,
    required String expiry,
    required int opening,
  }) async {
    final store = ref.read(storeProvider);
    final existing = widget.item;
    // The row as it stands right now, not as it stood when the page opened: a
    // sale, a purchase or a count may have moved the shelf since, and this page
    // must not write that movement back to where it was.
    final current = existing == null ? null : await store.itemById(existing.id);
    final base = current ?? existing;
    var id = existing?.id;
    if (id == null) {
      final all = await store.allItems();
      var maxId = 0;
      for (final item in all) {
        if (item.id > maxId) maxId = item.id;
      }
      id = maxId + 1;
    }
    // No code is invented here. A new item starts with none, and «اعمل كود»
    // on the item page makes one on his tap.
    final typed = _code.text.trim();
    final existingCode = (existing?.itemCode ?? '').trim();
    final code = typed.isNotEmpty ? typed : existingCode;
    // The list he edited, and nothing else. Checked once more against every
    // other item here, because another page may have taken a code since the
    // page opened: a barcode that answers to two products is a wrong sale
    // waiting at the scanner.
    final barcodes = <String>[
      for (final entry in _barcodes)
        if (entry.trim().isNotEmpty) entry.trim(),
    ];
    for (final entry in barcodes) {
      final owner = await _ownerOf(entry);
      if (owner != null) {
        if (!mounted) return;
        setState(() => _saving = false);
        _refuse(_takenMessage(owner, entry), palette);
        return;
      }
    }
    // Everything this page does not show is carried over from the row as it
    // is: the barcodes, the English and Arabic names, the company, the active
    // substance, the form, whether it is hidden. Editing a price used to write
    // a fresh row and drop all of that, which took the item off the scanner.
    final saved = Item(
      id: id,
      itemCode: code,
      name: name,
      commercialName: _blank(_commercial.text),
      activeSubstance: base?.activeSubstance,
      barcodes: barcodes,
      nameAr: base?.nameAr,
      englishName: base?.englishName,
      company: base?.company,
      matchState: base?.matchState,
      hidden: base?.hidden ?? false,
      category: _blank(_category.text),
      form: base?.form,
      shelfLocation: base?.shelfLocation,
      parts: parts,
      salesPrice: sales,
      costPrice: cost,
      stockPacks: base?.stockPacks ?? opening,
      stockUnits: base?.stockUnits ?? 0,
      minStockAlert: limit,
      // The page asks for a month. If the month is the one the row already
      // carried, the day it was entered with stays: an edit to the price must
      // not quietly move an expiry from the 28th to the first of the month.
      expiryDate: _keepDay(expiry, base?.expiryDate),
      updatedAt: DateTime.now().toIso8601String(),
      rev: (base?.rev ?? 0) + 1,
    );
    await store.upsertItem(saved);
    // An item he edits is an item the server has not been told about. Until
    // now only a sale or a purchase put one in the queue, so a name or a price
    // changed from this screen waited for the next full walk of the shelf.
    await store.enqueue(SyncOutboxEntry(
      id: 0,
      entity: SyncEntity.item,
      entityId: '${saved.id}',
      action: SyncAction.upsert,
      payload: jsonEncode(saved.toJson()),
      createdAt: saved.updatedAt,
      rev: saved.rev,
    ));
    // The boxes he already has on the shelf are written into the ledger too,
    // as the opening balance, so the item's own history starts where the shelf
    // does instead of at zero.
    if (existing == null && opening > 0) {
      await store.recordStockMovements([
        StockMovement(
          id: 'open-${saved.id}-${DateTime.now().microsecondsSinceEpoch}',
          itemId: saved.id,
          refType: 'open',
          refId: 'open',
          packsDelta: opening,
          unitsDelta: 0,
          at: DateTime.now().toIso8601String(),
          reason: 'رصيد افتتاحي',
        ),
      ]);
    }
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop(saved);
  }

  /// One message, in one place: under the button he just pressed, where he is
  /// looking. Saying it twice - once there and once in a strip above - reads as
  /// two problems.
  void _refuse(String message, Palette palette) {
    if (!mounted) return;
    setState(() => _error = message);
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return SubPage(
      title: _isNew ? 'إضافة صنف' : 'تعديل الصنف',
      subtitle: _isNew ? 'صنف جديد للمخزن' : _name.text.trim(),
      notice: NoticeLine(controller: _notice),
      back: '/inventory',
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: palette.danger),
              ),
            ),
          PageAction(
            label: 'حفظ الصنف',
            icon: Icons.check_rounded,
            busy: _saving,
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: palette.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('الباركود',
                          style: TextStyle(
                              fontSize: 11, color: palette.muted)),
                      const SizedBox(height: 3),
                      Text(
                        _code.text.trim().isEmpty
                            ? 'لسه مفيش باركود'
                            : _code.text.trim(),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _code.text.trim().isEmpty
                              ? palette.muted
                              : palette.ink,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: _scan,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Column(
                      children: [
                        Icon(Icons.qr_code_scanner_rounded,
                            size: 20, color: palette.accent),
                        const SizedBox(height: 2),
                        Text('امسح',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: palette.accent)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Every code the box carries, each one removable, and one field to
          // add another. A code that already answers to another product is
          // refused here by name, before anything is written.
          if (!_isNew) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(Radii.card),
                border: Border.all(color: palette.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('باركودات الصنف (${_barcodes.length})',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                  const SizedBox(height: 4),
                  for (final entry in List<String>.from(_barcodes))
                    Row(
                      children: [
                        InkWell(
                          onTap: () => setState(() {
                            _barcodes.remove(entry);
                            _error = null;
                          }),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(Icons.close_rounded,
                                size: 16, color: palette.danger),
                          ),
                        ),
                        const Spacer(),
                        Text(entry,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                                fontSize: 13,
                                color: palette.ink,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ])),
                        const SizedBox(width: 6),
                        if (entry == _barcodes.first)
                          Text('أساسي',
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                  fontSize: 10.5, color: palette.muted)),
                      ],
                    ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      SizedBox(
                        width: 84,
                        height: 38,
                        child: FilledButton(
                          onPressed: _addBarcode,
                          child: const Text('أضف',
                              style: TextStyle(fontSize: 12.5)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _newBarcode,
                          textDirection: TextDirection.ltr,
                          keyboardType: TextInputType.number,
                          onSubmitted: (_) => _addBarcode(),
                          decoration: const InputDecoration(
                            isDense: true,
                            hintText: 'باركود جديد',
                            border: OutlineInputBorder(),
                          ),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          InsetList(
            children: [
              _field('اسم الصنف', 'عربي كما هو على العلبة', _name),
              _field('الاسم التجاري', 'لاتيني', _commercial),
              _field('المجموعة', 'للتصنيف والبحث', _category),
              _field('شرائط في العلبة', 'للبيع بالشريط', _parts, numeric: true),
              _field('سعر الجمهور', 'للمريض', _sales,
                  numeric: true, decimal: true),
              _field('سعر الصيدلي', 'من المورد', _cost,
                  numeric: true, decimal: true),
              if (_isNew)
                _field('الرصيد في الرف', 'العلب اللي عندك دلوقتي', _stock,
                    numeric: true),
              _field('حد الطلب', 'ينبّه عند النزول تحته', _limit,
                  numeric: true),
              _field('تاريخ الصلاحية', 'من العلبة', _expiry, monthYear: true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _field(
    String label,
    String hint,
    TextEditingController controller, {
    bool numeric = false,
    bool decimal = false,
    bool monthYear = false,
  }) {
    final palette = kPalette;
    final value = controller.text.trim();
    return InsetRow(
      title: label,
      subtitle: hint,
      onTap: () => _editField(label, hint, controller,
          numeric: numeric, decimal: decimal, monthYear: monthYear),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value.isEmpty ? '—' : value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: value.isEmpty ? palette.muted : palette.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_left_rounded, size: 16, color: palette.muted),
        ],
      ),
    );
  }
}

String? _blank(String input) {
  final text = input.trim();
  return text.isEmpty ? null : text;
}

/// `09/2027` from the stored ISO date.
String _monthYear(String isoDate) {
  final date = DateTime.tryParse(isoDate);
  if (date == null) return '';
  return '${date.month.toString().padLeft(2, '0')}/${date.year}';
}

/// `09/2027` typed by the pharmacist becomes the first of that month, the
/// same shape the supplier invoice writes. Empty means no expiry.
/// The month he typed, keeping the day the row already had when it is the same
/// month: «03/2027» over a row dated 2027-03-28 stays the 28th.
String _keepDay(String month, String? previous) {
  if (month.isEmpty || previous == null) return month;
  if (!previous.startsWith('$month-')) return month;
  final day = previous.length >= 10 ? previous.substring(8, 10) : '01';
  return '$month-$day';
}

String? _isoMonth(String input) {
  final text = input.trim();
  if (text.isEmpty) return '';
  final pieces = text.split('/');
  if (pieces.length != 2) return null;
  final month = int.tryParse(pieces[0]);
  final year = int.tryParse(pieces[1]);
  if (month == null || year == null) return null;
  if (month < 1 || month > 12) return null;
  if (year < 2000 || year > 2100) return null;
  return '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-01';
}
