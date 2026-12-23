import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/scan_lookup.dart';

import '../../data/providers.dart';
import '../../data/arabic_counts.dart';
import '../../data/label_printer.dart';
import '../../theme/tokens.dart';
import '../../widgets/barcode_sheet.dart';
import '../../widgets/sub_page.dart';
import 'label_print.dart';

/// طباعة الباركود — page 18. One item's label at 38 x 25 mm, the price and the
/// expiry on it, and how many copies. The printer itself waits for the app to
/// land on his phone.
class BarcodeScreen extends ConsumerStatefulWidget {
  const BarcodeScreen({super.key});

  @override
  ConsumerState<BarcodeScreen> createState() => _BarcodeScreenState();
}

class _BarcodeScreenState extends ConsumerState<BarcodeScreen> {
  /// The shop's own name, the one he typed in الإعدادات: it is on the label.
  String _shop = 'صيدلية النور';

  Future<void> _loadShopName() async {
    final values = await ref.read(storeProvider).appSettings();
    if (!mounted) return;
    setState(() => _shop = values['shop_name'] ?? 'صيدلية النور');
  }

  final TextEditingController _search = TextEditingController();
  List<Item> _results = const [];
  Item? _item;
  int _copies = 4;

  @override
  void initState() {
    super.initState();
    _loadShopName();
    _first();
  }

  Future<void> _first() async {
    final items = await ref.read(storeProvider).allItems();
    if (!mounted || items.isEmpty) return;
    setState(() => _item = items.first);
  }

  Future<void> _searchItems(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _results = const []);
      return;
    }
    final items = await ref.read(storeProvider).searchItems(query, limit: 5);
    if (!mounted) return;
    setState(() => _results = items);
  }

  Future<void> _scan() async {
    final code = await scanBarcode(context);
    if (code == null || !mounted) return;
    final item = await itemForScan(ref.read(storeProvider), code);
    if (!mounted) return;
    if (item == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('مفيش صنف بالباركود $code')),
      );
      return;
    }
    setState(() => _item = item);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final item = _item;
    return SubPage(
      title: 'ملصق بسعر الجمهور',
      subtitle: 'طباعة الباركود',
      actionIcon: Icons.qr_code_scanner,
      onAction: _scan,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    onChanged: _searchItems,
                    style: TextStyle(fontSize: 14, color: palette.ink),
                    decoration: const InputDecoration(
                      isDense: true,
                      hintText: 'امسح أو ابحث عن الصنف',
                      prefixIcon: Icon(Icons.search, size: 20),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: _scan,
                  borderRadius: BorderRadius.circular(Radii.field),
                  child: Container(
                    height: 44,
                    width: 60,
                    decoration: BoxDecoration(
                      color: palette.tint,
                      borderRadius: BorderRadius.circular(Radii.field),
                    ),
                    child: Icon(Icons.qr_code_scanner,
                        size: 22, color: palette.ink),
                  ),
                ),
              ],
            ),
          ),
          if (_results.isNotEmpty)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              decoration: BoxDecoration(
                border: Border.all(color: palette.line),
                borderRadius: BorderRadius.circular(Radii.card),
              ),
              child: Column(
                children: [
                  for (final result in _results)
                    InkWell(
                      onTap: () {
                        setState(() {
                          _item = result;
                          _results = const [];
                        });
                        _search.clear();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(result.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: palette.ink)),
                            ),
                            Text(result.salesPrice.grouped,
                                style: TextStyle(
                                    fontSize: 12, color: palette.muted)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (item == null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text('اختار صنف لعرض الملصق',
                    style:
                        TextStyle(fontSize: 14, color: palette.muted)),
              ),
            )
          else ...[
            Container(
              margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                color: palette.surface,
                border: Border.all(color: palette.line),
                borderRadius: BorderRadius.circular(Radii.card),
              ),
              child: Column(
                children: [
                  Text(_shop,
                      style: TextStyle(
                          fontSize: 10, color: palette.muted)),
                  const SizedBox(height: 4),
                  Text(
                    item.parts > 1
                        ? '${item.name} · ${partsInBox(item.parts, form: item.form)}'
                        : item.name,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: palette.ink),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 44,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _bars(item),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(item.itemCode,
                      style: TextStyle(
                          fontSize: 11.5,
                          letterSpacing: 2,
                          color: palette.ink,
                          fontFeatures: const [FontFeature.tabularFigures()])),
                  const SizedBox(height: 6),
                  Text(item.salesPrice.grouped,
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
              child: Row(
                children: [
                  Text('عدد الملصقات',
                      style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                  const Spacer(),
                  _stepper(palette),
                ],
              ),
            ),
            ListRow(
              title: 'مقاس الطباعة',
              subtitle: 'طابعة الباركود الحرارية',
              value: '\u200E38 × 25',
            ),
            ListRow(
              title: 'السعر على الملصق',
              subtitle: 'سعر الجمهور ${item.salesPrice.grouped}',
              value: 'ظاهر',
            ),
            ListRow(
              title: 'تاريخ الصلاحية',
              subtitle: 'من العلبة · ${_expiry(item.expiryDate)}',
              value: 'ظاهر',
            ),
            ListRow(
              title: 'اسم الصيدلية',
              subtitle: 'يظهر أعلى الملصق',
              value: 'ظاهر',
            ),
          ],
        ],
      ),
      footer: PageAction(
        label: 'طباعة $_copies ملصقات',
        icon: Icons.print_outlined,
        onPressed: item == null
            ? null
            : () async {
                // Straight down the USB cable: no Android dialog, no picker.
                final result = await const LabelPrinter().print(
                  store: ref.read(storeProvider),
                  item: item,
                  copies: _copies,
                  pharmacy: _shop,
                );
                if (!context.mounted) return;
                final messenger = ScaffoldMessenger.of(context);
                if (result.ok) {
                  messenger.showSnackBar(SnackBar(
                      content: Text(result.note ??
                          'الليبل طلع على ${result.device}')));
                  return;
                }
                messenger.showSnackBar(SnackBar(
                  content: Text(result.message ?? ''),
                  action: SnackBarAction(
                    label: 'اطبع من أندرويد',
                    onPressed: () => printLabels(
                        item: item, copies: _copies, pharmacy: _shop),
                  ),
                ));
              },
      ),
    );
  }

  Widget _stepper(Palette palette) {
    return Row(
      children: [
        InkWell(
          onTap: () => setState(() => _copies = _copies > 1 ? _copies - 1 : 1),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: palette.tint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.remove, size: 18, color: palette.ink),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('$_copies',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: palette.ink)),
        ),
        InkWell(
          onTap: () => setState(() => _copies = _copies + 1),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: palette.tint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.add, size: 18, color: palette.ink),
          ),
        ),
      ],
    );
  }

  List<Widget> _bars(Item item) {
    final seed = item.itemCode.codeUnits.fold<int>(7, (a, b) => a * 31 + b);
    final bars = <Widget>[];
    var value = seed;
    for (var i = 0; i < 38; i++) {
      value = (value * 1103515245 + 12345) & 0x7fffffff;
      final width = 1.0 + (value % 4);
      bars.add(Container(
        width: width,
        margin: const EdgeInsets.only(left: 1.6),
        color: kPalette.ink,
      ));
    }
    return bars;
  }

  String _expiry(String iso) {
    final parts = iso.split('-');
    if (parts.length >= 2) return '${parts[1]}/${parts[0]}';
    return iso.isEmpty ? '—' : iso;
  }
}
