import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/arabic_counts.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/nav.dart';

/// المخازن — the stock as it is saved: every item with its balance, its limit
/// and its price. The three sub-tabs are the same list filtered, so the counts
/// in the tabs are the counts of the rows underneath them.
class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  late Future<List<Item>> _items;
  int _tab = 0;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _items = ref.read(storeProvider).allItems();
  }

  List<Item> _view(List<Item> all) {
    final now = DateTime.now();
    // A hidden item is off the shelf: it keeps its history but is not listed.
    var rows = all.where((item) => !item.hidden).toList();
    if (_tab == 1) {
      rows = rows.where((item) => item.isBelowMin).toList();
    }
    if (_tab == 2) {
      rows = rows
          .where((item) =>
              item.stockPacks > 0 &&
              daysToExpiry(item.expiryDate, now) <= 90)
          .toList();
    }
    if (_query.trim().isNotEmpty) {
      final q = _query.trim();
      rows = rows
          .where((item) =>
              item.name.contains(q) || item.itemCode.contains(q))
          .toList();
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Scaffold(
      bottomNavigationBar: const AppNavBar(active: 2),
      body: SafeArea(
        child: FutureBuilder<List<Item>>(
          future: _items,
          builder: (context, snapshot) {
            final all = snapshot.data ?? const <Item>[];
            final now = DateTime.now();
            final low =
                all.where((item) => !item.hidden && item.isBelowMin).length;
            final expiring = all
                .where((item) =>
                    item.stockPacks > 0 &&
                    daysToExpiry(item.expiryDate, now) <= 90)
                .length;
            final value = all.fold(
                Money.zero,
                (Money sum, Item item) =>
                    sum + item.salesPrice.times(item.stockPacks));
            final rows = _view(all);
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Row(
                    children: [
                      Icon(Icons.filter_list, size: 22, color: palette.ink),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: _openNew,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(Icons.add, size: 24, color: palette.accent),
                        ),
                      ),
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${kItems.of(all.length)} · قيمة ${value.grouped}',
                              style: TextStyle(
                                  fontSize: 12, color: palette.muted)),
                          Text('مخزون الصيدلية',
                              style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: palette.ink,
                                  letterSpacing: -0.6)),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    border: Border.symmetric(
                        horizontal: BorderSide(color: palette.line)),
                  ),
                  child: Row(
                    children: [
                      _tabButton('الأصناف', 0),
                      _tabButton('نواقص $low', 1),
                      _tabButton('صلاحية $expiring', 2),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    style: TextStyle(fontSize: 14, color: palette.ink),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'ابحث بالاسم أو الباركود',
                      hintStyle:
                          TextStyle(fontSize: 13, color: palette.muted),
                      prefixIcon:
                          Icon(Icons.search, size: 20, color: palette.muted),
                      filled: true,
                      fillColor: palette.surface,
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(Radii.field),
                        borderSide: BorderSide(color: palette.line),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(Radii.field),
                        borderSide: BorderSide(color: palette.line),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: rows.isEmpty
                      ? Center(
                          child: Text('مفيش أصناف هنا',
                              style: TextStyle(
                                  fontSize: 13, color: palette.muted)),
                        )
                      : ListView.separated(
                          padding: EdgeInsets.zero,
                          itemCount: rows.length,
                          separatorBuilder: (_, __) =>
                              Divider(height: 1, color: palette.line),
                          itemBuilder: (context, i) {
                            final item = rows[i];
                            return InkWell(
                              onTap: () async {
                                final saved =
                                    await context.push<Item>('/item', extra: item);
                                if (saved == null) return;
                                setState(() {
                                  _items = ref.read(storeProvider).allItems();
                                });
                              },
                              child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(item.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w600,
                                                color: palette.ink)),
                                        Text(
                                          'الحد ${item.minStockAlert} · ${item.salesPrice.grouped} جمهور',
                                          style: TextStyle(
                                              fontSize: 10.5,
                                              color: palette.muted),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('${item.stockPacks}',
                                          style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                              color: palette.ink)),
                                      const SizedBox(height: 2),
                                      _badge(item, palette),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _openNew() async {
    final created = await context.push<Item>('/item-edit');
    if (created == null || !mounted) return;
    await context.push<void>('/item', extra: created);
    if (!mounted) return;
    setState(() {
      _items = ref.read(storeProvider).allItems();
    });
  }

  Widget _badge(Item item, Palette palette) {
    late final String label;
    late final Color bg;
    late final Color fg;
    if (item.stockPacks <= 0) {
      label = 'خلص';
      bg = palette.hot;
      fg = palette.danger;
    } else if (item.isBelowMin) {
      label = 'ناقص';
      bg = palette.hot;
      fg = palette.danger;
    } else {
      label = 'متوفر';
      bg = palette.tint;
      fg = palette.muted;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 10, fontWeight: FontWeight.w700, color: fg)),
    );
  }

  Widget _tabButton(String label, int index) {
    final palette = kPalette;
    final on = _tab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                  color: on ? palette.accent : Colors.transparent, width: 2),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: on ? FontWeight.w700 : FontWeight.w600,
              color: on ? palette.ink : palette.muted,
            ),
          ),
        ),
      ),
    );
  }
}
