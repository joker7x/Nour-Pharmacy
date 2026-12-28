import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/label_printer.dart';
import '../../data/providers.dart';
import '../../data/arabic_counts.dart';
import '../../data/generated_code.dart';
import '../../data/balance_text.dart';
import '../../theme/tokens.dart';
import '../../widgets/barcode_sheet.dart';
import '../../widgets/states.dart';
import '../../widgets/common.dart';
import '../../widgets/notice.dart';
import '../../widgets/sub_page.dart';
import '../purchase/purchase_controller.dart';

/// 07 — تفاصيل الصنف: what the shelf holds, what it sells for, and the
/// movements that brought it to this number. The one action is ordering more
/// of it from the supplier, at the pharmacist's price.
class ItemScreen extends ConsumerStatefulWidget {
  const ItemScreen({super.key, required this.item});

  final Item item;

  @override
  ConsumerState<ItemScreen> createState() => _ItemScreenState();
}

class _ItemScreenState extends ConsumerState<ItemScreen> {
  late Item _item;
  late Future<List<StockMovement>> _movements;
  final NoticeController _notice = NoticeController();

  @override
  void dispose() {
    _notice.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _item = widget.item;
    _movements = ref.read(storeProvider).movementsForItem(_item.id);
  }

  void _reload(Item item) {
    setState(() {
      _item = item;
      _movements = ref.read(storeProvider).movementsForItem(item.id);
    });
  }

  Future<void> _edit() async {
    final saved = await context.push<Item>('/item-edit', extra: _item);
    if (saved != null) _reload(saved);
  }

  /// A code for an item that has none, made on his tap and nowhere else.
  ///
  /// It writes one field. The code is checked against every item's code and
  /// every barcode in the catalogue first, so a sticker cannot scan to a
  /// different product, and it lives in the same barcode field he edits.
  Future<void> _makeCode() async {
    final store = ref.read(storeProvider);
    final code = await nextFreeCode(store);
    await store.upsertItem(_item.copyWith(
      itemCode: code,
      barcodes: [code],
      updatedAt: DateTime.now().toIso8601String(),
    ));
    if (!mounted) return;
    final fresh = await store.itemById(_item.id);
    setState(() {
      if (fresh != null) _item = fresh;
    });
    if (!mounted) return;
    _notice.say('الكود $code — اطبع الليبل من هنا');
  }

  /// Hides the item from the shelf and from selling, without touching its
  /// history: old invoices and tickets keep pointing at it. Asked once.
  Future<void> _toggleHidden() async {
    final hide = !_item.hidden;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kPalette.surface,
        title: Text(hide ? 'حذف الصنف' : 'إرجاع الصنف',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: kPalette.ink)),
        content: Text(
          hide
              ? 'الصنف هيتشال من المخزن والبيع. فواتيره القديمة تفضل زي ما هي، '
                  'وتلاقيه في المخزن تحت «المحذوفة» لو حبيت ترجّعه.'
              : 'الصنف هيرجع يظهر في المخزن والبيع.',
          style: TextStyle(fontSize: 13.5, color: kPalette.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('رجوع',
                style: TextStyle(fontSize: 14, color: kPalette.ink)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(hide ? 'اخفيه' : 'رجّعه',
                style: TextStyle(fontSize: 14, color: kPalette.accent)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final updated = _item.copyWith(hidden: hide);
    await ref.read(storeProvider).upsertItem(updated);
    if (!mounted) return;
    _reload(updated);
  }

  /// One tap from the item to a label on the printer: no dialog, no picker.
  ///
  /// The exception is an item with nothing to carry in its bar. A sticker
  /// without a bar is worth little, so the first thing offered is to record
  /// the barcode off the box — the manufacturer's own, which his scanner
  /// already finds. A bar-less label stays possible, as the fallback.
  Future<void> _printLabel({int copies = 1}) async {
    final store = ref.read(storeProvider);
    var noBar = false;
    if (_item.itemCode.trim().isEmpty && _item.barcodes.isEmpty) {
      final code = await _askForBarcode();
      if (code == null) return;
      if (code.isEmpty) {
        noBar = true;
      } else {
        await store.upsertItem(_item.copyWith(
          itemCode: code,
          barcodes: [code],
          updatedAt: DateTime.now().toIso8601String(),
        ));
        final fresh = await store.itemById(_item.id);
        if (fresh != null && mounted) setState(() => _item = fresh);
      }
    }
    final settings = await store.appSettings();
    final shop = (settings['shop_name'] ?? '').trim();
    final result = await const LabelPrinter().print(
      store: store,
      item: _item,
      copies: copies,
      pharmacy: shop.isEmpty ? 'الصيدلية' : shop,
      allowNoBar: noBar,
    );
    if (!mounted) return;
    _notice.say(result.ok
        ? (result.note ?? 'الليبل طلع على ${result.device}')
        : (result.message ?? 'الليبل مطلعش'));
  }

  /// «سجّل باركود العلبة» — scanned off the box or typed, saved to the one
  /// barcode field. Empty string means «اطبع من غير بار», null means he
  /// backed out.
  Future<String?> _askForBarcode() async {
    final typed = TextEditingController();
    final answer = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
            18, 16, 18, 18 + MediaQuery.of(sheetContext).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('الصنف ده مفيهوش باركود',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: kPalette.ink)),
            const SizedBox(height: 4),
            Text('سجّل باركود العلبة — هو اللي بيتقرا على الكاشير بعد كده',
                style: TextStyle(fontSize: 12, color: kPalette.muted)),
            const SizedBox(height: 12),
            TextField(
              controller: typed,
              autofocus: true,
              textAlign: TextAlign.end,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'باركود العلبة'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(''),
                    child: Text('اطبع من غير بار',
                        style: TextStyle(fontSize: 13, color: kPalette.ink)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final code = await scanBarcode(sheetContext);
                      if (code != null) {
                        Navigator.of(sheetContext).pop(code.trim());
                      }
                    },
                    child: Text('امسح العلبة',
                        style: TextStyle(fontSize: 13, color: kPalette.accent)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () {
                final code = typed.text.trim();
                if (code.isNotEmpty) Navigator.of(sheetContext).pop(code);
              },
              child: const Text('احفظ الباركود',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
    typed.dispose();
    return answer;
  }

  /// How many stickers for this item: one tap prints one, a long press asks.
  Future<void> _askCopies() async {
    final copies = await showModalBottomSheet<int>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Text('كام ليبل للصنف ده؟',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: kPalette.ink)),
            ),
            for (final count in const [1, 2, 3, 4, 5, 6])
              ListTile(
                dense: true,
                title: Text('$count',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: kPalette.ink)),
                onTap: () => Navigator.of(sheet).pop(count),
              ),
          ],
        ),
      ),
    );
    if (copies == null || !mounted) return;
    await _printLabel(copies: copies);
  }

  void _order() {
    ref.read(purchaseControllerProvider.notifier).addItem(_item);
    context.go('/purchase');
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final parts = _item.parts;
    final balance = balanceText(_item);
    final expiry = _expiryLabel(_item.expiryDate);
    final caption = [
      'حد الطلب ${_item.minStockAlert}',
      if (expiry.isNotEmpty) 'صلاحية $expiry',
      if (parts > 1) partsInBox(parts, form: _item.form),
    ].join(' · ');

    return SubPage(
      notice: NoticeLine(controller: _notice),
      title: _item.name,
      subtitle: _itemHeadline(_item),
      back: '/inventory',
      // Three controls, not five: print (the thing he does from here all day)
      // and one menu for everything else.
      actionIcon: Icons.print_rounded,
      onAction: _printLabel,
      extraActions: [
        PopupMenuButton<int>(
          icon: Icon(Icons.more_vert_rounded, size: 20, color: palette.ink),
          onSelected: (choice) {
            switch (choice) {
              case 0:
                context.push<void>('/item-history', extra: _item);
              case 1:
                _edit();
              case 2:
                _askCopies();
              case 3:
                _makeCode();
              case 4:
                _toggleHidden();
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 0, child: Text('حركة الصنف')),
            const PopupMenuItem(value: 1, child: Text('عدّل الصنف')),
            const PopupMenuItem(value: 2, child: Text('اطبع ليبل — عدد النسخ')),
            // Only when the item has no code: one tap, one field, checked
            // against the whole catalogue before it is written.
            if (_item.itemCode.trim().isEmpty && !_item.hidden)
              const PopupMenuItem(value: 3, child: Text('اعمل كود')),
            PopupMenuItem(
              value: 4,
              child: Text(_item.hidden ? 'إرجاع الصنف' : 'حذف الصنف'),
            ),
          ],
        ),
      ],
      footer: PageAction(
        label: 'طلب من المورد · ${_item.costPrice.grouped}',
        icon: Icons.local_shipping_rounded,
        onPressed: _order,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
        children: [
          // The merge leaves a doubt here rather than writing it: say so, in
          // full, before anything else on the page.
          if (isReviewMark(_item.matchState)) ...[
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: palette.warm,
                borderRadius: BorderRadius.circular(Radii.card),
              ),
              child: Row(
                textDirection: TextDirection.rtl,
                children: [
                  Icon(Icons.flag_rounded, size: 18, color: palette.onWarm),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'الصنف ده محتاج مراجعة يدوية · '
                      '${reviewLabelAr(_item.matchState!)}',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                          color: palette.onWarm),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          Panel(
            tonal: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('الرصيد',
                    style: TextStyle(fontSize: 12, color: palette.muted)),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      balance.main,
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w700,
                        color:
                            balance.negative ? palette.danger : palette.ink,
                        letterSpacing: -1.6,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(balance.unit,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: balance.negative
                                ? palette.danger
                                : palette.muted)),
                    if (balance.tail != null) ...[
                      const SizedBox(width: 6),
                      Text(balance.tail!,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: palette.muted)),
                    ],
                  ],
                ),
                if (caption.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(caption,
                      style:
                          TextStyle(fontSize: 11.5, color: palette.muted)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: palette.line)),
            ),
            child: Row(
              children: [
                _price('سعر الجمهور', _item.salesPrice.grouped),
                // A cost of 0 in his catalog is unknown, not free, so it is
                // not printed as a price.
                _price('سعر الصيدلي',
                    _item.costPrice.isZero ? 'مش معروف' : _item.costPrice.grouped),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const SectionTitle('حركة الصنف'),
          FutureBuilder<List<StockMovement>>(
            future: _movements,
            builder: (context, snapshot) {
              final rows = snapshot.data ?? const <StockMovement>[];
              if (snapshot.connectionState != ConnectionState.done) {
                return const SizedBox(height: 60);
              }
              if (rows.isEmpty) {
                // Nothing to filter here and nothing to undo: the item simply
                // has not moved yet, and the card says so instead of leaving a
                // grey sentence in the middle of the page.
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: EmptyState(
                    icon: Icons.timeline_rounded,
                    title: 'مفيش حركة على الصنف',
                    reason: 'لسه محصلش بيع ولا شراء ولا جرد للصنف ده',
                  ),
                );
              }
              return InsetList(
                children: [
                  for (final movement in rows)
                    InsetRow(
                      title: _movementTitle(movement),
                      subtitle: _movementWhen(movement.at),
                      trailing: Text(
                        _movementDelta(movement, parts),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: palette.ink,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _price(String label, String value) {
    final palette = kPalette;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(label,
              style: TextStyle(fontSize: 11, color: palette.muted)),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: palette.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  String _movementTitle(StockMovement movement) {
    if (movement.reason.isNotEmpty) return movement.reason;
    return switch (movement.refType) {
      'open' => 'رصيد افتتاحي',
      'sale' => 'فاتورة بيع',
      'purchase' => 'فاتورة مورد',
      'purchase_return' => 'مرتجع للمورد',
      'sale_return' => 'مرتجع من عميل',
      _ => 'تسوية مخزن',
    };
  }

  String _movementDelta(StockMovement movement, int parts) {
    final packs = movement.packsDelta;
    final units = movement.unitsDelta;
    final buffer = StringBuffer();
    if (packs != 0) buffer.write(packs > 0 ? '+$packs' : '$packs');
    if (units != 0) {
      if (buffer.isNotEmpty) buffer.write(' · ');
      buffer.write(units > 0 ? '+$units' : '$units');
    }
    if (buffer.isEmpty) buffer.write('0');
    if (units != 0) buffer.write(' شريط');
    return buffer.toString();
  }
}

String _itemHeadline(Item item) {
  final bits = <String>[
    item.itemCode,
    if ((item.category ?? '').trim().isNotEmpty) item.category!.trim(),
    if ((item.shelfLocation ?? '').trim().isNotEmpty)
      'رف ${item.shelfLocation!.trim()}',
  ];
  return bits.join(' · ');
}

/// `09/2027` from the stored ISO date, empty when the item has none.
String _expiryLabel(String isoDate) {
  final date = DateTime.tryParse(isoDate);
  if (date == null) return '';
  return '${date.month.toString().padLeft(2, '0')}/${date.year}';
}

/// `17/12 · 2:01 م` — the same day/time shape the design uses.
String _movementWhen(String iso) {
  final at = DateTime.tryParse(iso);
  if (at == null) return '';
  final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final minute = at.minute.toString().padLeft(2, '0');
  final suffix = at.hour < 12 ? 'ص' : 'م';
  return '${at.day.toString().padLeft(2, '0')}/'
      '${at.month.toString().padLeft(2, '0')} · $hour:$minute $suffix';
}
