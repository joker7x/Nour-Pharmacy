import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/arabic_counts.dart';
import '../../data/balance_text.dart';
import '../../data/shortages.dart';
import '../../data/stock_value.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/nav.dart';

/// المخازن — the stock as it is saved: every item with its balance, its limit
/// and its price. The three sub-tabs are the same list filtered, so the counts
/// in the tabs are the counts of the rows underneath them.
///
/// Two more filters sit under the search: the four sections of the shop's own
/// list, each with the number of rows in it, and the row's match state (how
/// the row was tied to that list, or what still needs a look).
class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

/// The sections in the order the shop's list names them. Anything the list
/// carries that is not one of these is shown after them, under its own name.
const List<String> kSectionOrder = [
  'أدوية',
  'مستحضرات وعناية',
  'مستلزمات وأجهزة',
  'أغذية وألبان',
];

/// The match states, in the order he reads them: the two that are settled
/// first, then the ones that need a look, then the row that did not match.
const List<String> kStateOrder = [
  'باركود',
  'اسم',
  'راجع الاسم',
  'راجع الجرعة',
  'راجع الباركود',
  'راجع عدد العلبة',
  'مش متطابق',
];

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  /// The shelf as it is saved, with the items an operation has touched beside
  /// it: نواقص is built from that set, so it starts empty and fills as he
  /// sells, buys and orders. The two load together, so the count in the tab
  /// can never describe a different moment than the rows under it.
  late Future<({List<Item> items, Set<int> moved})> _shelf;
  int _tab = 0;
  String _query = '';
  String? _section;
  String? _state;

  /// المخزون opens on what he actually has on the shelf; the catalog holds
  /// every item he could buy, and الكل is how he reaches the rest.
  bool _all = false;

  /// Show the deleted items instead of the shelf, so one can be put back.
  bool _deleted = false;

  @override
  void initState() {
    super.initState();
    _shelf = _load();
  }

  Future<({List<Item> items, Set<int> moved})> _load() async {
    final store = ref.read(storeProvider);
    final items = await store.allItems();
    final moved = await store.movedItemIds();
    return (items: items, moved: moved);
  }

  List<Item> _view(List<Item> all, Set<int> moved) {
    final now = DateTime.now();
    // A deleted item is off the shelf: it keeps its history but is not listed
    // in the shop. The «المحذوفة» chip brings the deleted ones back into view
    // so one can be put back.
    var rows =
        all.where((item) => _deleted ? item.hidden : !item.hidden).toList();
    if (_tab == 1) {
      // نواقص: an item an operation has touched that is under its own limit.
      // It starts empty and fills as he works; an item he never touched is not
      // a shortage, even at zero. The shelf filter does not apply here, or an
      // item sold down to nothing would drop out of the list.
      rows = rows.where((item) => isShortage(item, moved)).toList();
    } else {
      if (!_all) {
        // Everything with a balance, including the items that went below zero.
        rows = rows
            .where((item) => item.stockPacks != 0 || item.stockUnits != 0)
            .toList();
      }
      if (_tab == 2) {
        rows = rows
            .where((item) =>
                item.stockPacks > 0 && daysToExpiry(item.expiryDate, now) <= 90)
            .toList();
      }
    }
    if (_section != null) {
      rows = rows.where((item) => item.category == _section).toList();
    }
    if (_state != null) {
      rows = rows.where((item) => item.matchState == _state).toList();
    }
    if (_query.trim().isNotEmpty) {
      final q = _query.trim();
      rows = rows
          .where((item) =>
              item.name.contains(q) ||
              item.itemCode.contains(q) ||
              (item.barcode?.contains(q) ?? false))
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
        child: FutureBuilder<({List<Item> items, Set<int> moved})>(
          future: _shelf,
          builder: (context, snapshot) {
            final all = snapshot.data?.items ?? const <Item>[];
            final moved = snapshot.data?.moved ?? const <int>{};
            final now = DateTime.now();
            final low = all.where((item) => isShortage(item, moved)).length;
            final expiring = all
                .where((item) =>
                    item.stockPacks > 0 &&
                    daysToExpiry(item.expiryDate, now) <= 90)
                .length;
            final rows = _view(all, moved);
            // The figures follow the rows on screen, so they always tie to
            // what he is looking at.
            final value = stockValue(rows);
            final cost = stockValue(rows, atCost: true);
            final sections = <String>[];
            for (final name in kSectionOrder) {
              if (all.any((item) => item.category == name)) sections.add(name);
            }
            for (final item in all) {
              final name = item.category;
              if (name == null || name.isEmpty || sections.contains(name)) {
                continue;
              }
              sections.add(name);
            }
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
                          child:
                              Icon(Icons.add, size: 24, color: palette.accent),
                        ),
                      ),
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${kItems.of(rows.length)} · بيع ${value.grouped}',
                              style: TextStyle(
                                  fontSize: 11.5, color: palette.muted)),
                          Text('تكلفة ${cost.grouped}',
                              style: TextStyle(
                                  fontSize: 11.5, color: palette.muted)),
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
                      _tabButton('نواقص ${groupDigits(low)}', 1),
                      // The number alone reads as «108 about to expire», and
                      // a third of them are already past their date. The tab
                      // says the window it counts.
                      _tabButton('صلاحية ${groupDigits(expiring)}', 2,
                          note: 'خلال 90 يوم'),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    style: TextStyle(fontSize: 14, color: palette.ink),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'ابحث بالاسم أو الباركود',
                      hintStyle: TextStyle(fontSize: 13, color: palette.muted),
                      prefixIcon:
                          Icon(Icons.search, size: 20, color: palette.muted),
                      filled: true,
                      fillColor: palette.surface,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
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
                // The sections of the shop's own list, on one line whatever
                // the counts say: each chip shrinks its own label rather than
                // pushing the row onto a second line.
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final name in sections)
                        _filterChip(
                          label: name,
                          count: all
                              .where((item) =>
                                  !item.hidden && item.category == name)
                              .length,
                          on: _section == name,
                          onTap: () => setState(
                              () => _section = _section == name ? null : name),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: Row(
                    children: [
                      Flexible(
                        child: _filterChip(
                          label: _all ? 'الكل' : 'فيه رصيد',
                          count: null,
                          on: _all,
                          onTap: () => setState(() => _all = !_all),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: _filterChip(
                          label: _state ?? 'الحالة',
                          count: null,
                          on: _state != null,
                          onTap: _openStateFilter,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: _filterChip(
                          label: 'المحذوفة',
                          count: all.where((item) => item.hidden).length,
                          on: _deleted,
                          onTap: () => setState(() => _deleted = !_deleted),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _section == null && _state == null && _all
                              ? kItems.of(all.length)
                              : '${kItems.of(rows.length)} من ${groupDigits(all.length)}',
                          textAlign: TextAlign.start,
                          style: TextStyle(fontSize: 11, color: palette.muted),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: palette.line),
                Expanded(
                  child: rows.isEmpty
                      ? Center(
                          // A search that found nothing says so, and says what
                          // it looked for. «مفيش أصناف هنا» under a typed name
                          // reads as if the shelf were empty.
                          child: Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              _query.trim().isEmpty
                                  ? 'مفيش أصناف هنا'
                                  : 'مفيش نتايج عن «${_query.trim()}»',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 13, color: palette.muted),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: EdgeInsets.zero,
                          itemCount: rows.length,
                          separatorBuilder: (_, __) =>
                              Divider(height: 1, color: palette.line),
                          itemBuilder: (context, i) {
                            final item = rows[i];
                            final balance = balanceText(item);
                            return InkWell(
                              onTap: () async {
                                final saved = await context.push<Item>('/item',
                                    extra: item);
                                if (saved == null) return;
                                setState(() {
                                  _shelf = _load();
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 10),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(item.name,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                        fontSize: 13.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: palette.ink)),
                                              ),
                                              if (item.matchState != null) ...[
                                                const SizedBox(width: 6),
                                                _stateChip(item.matchState!),
                                              ],
                                            ],
                                          ),
                                          // Two medicines can carry one name
                                          // and two prices: same drug, another
                                          // company, another box. The company
                                          // and the box size sit under the name
                                          // so he can tell them apart without
                                          // opening either.
                                          if (_maker(item) != null) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              _maker(item)!,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                  fontSize: 10.5,
                                                  color: palette.muted),
                                            ),
                                          ],
                                          const SizedBox(height: 2),
                                          Text(
                                            // The digits alone: the chip
                                            // above already says باركود, and
                                            // the word twice read as a second
                                            // barcode on the row.
                                            item.barcodes.isEmpty
                                                ? 'مفيش باركود'
                                                : item.barcodes.length == 1
                                                    ? item.barcodes.first
                                                    : '${item.barcodes.first} +${item.barcodes.length - 1}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: 10.5,
                                                color: item.barcodes.isEmpty
                                                    ? palette.muted
                                                    : palette.ink),
                                          ),
                                          Text(
                                            item.minStockAlert > 0
                                                ? 'الحد ${item.minStockAlert} · ${item.salesPrice.grouped} جمهور'
                                                : '${item.salesPrice.grouped} جمهور',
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
                                        Text(balance.main,
                                            style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                color: balance.negative
                                                    ? palette.danger
                                                    : palette.ink)),
                                        if (balance.tail != null)
                                          Text(balance.tail!,
                                              style: TextStyle(
                                                  fontSize: 10,
                                                  color: palette.muted)),
                                        const SizedBox(height: 2),
                                        _badge(item, palette, moved),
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

  Future<void> _openStateFilter() async {
    final all = (await _shelf).items;
    if (!mounted) return;
    final counts = <String, int>{};
    for (final item in all) {
      final state = item.matchState;
      if (state == null) continue;
      counts[state] = (counts[state] ?? 0) + 1;
    }
    final states = [
      for (final state in kStateOrder)
        if (counts.containsKey(state)) state,
      for (final state in counts.keys)
        if (!kStateOrder.contains(state)) state,
    ];
    final picked = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) => _StateSheet(
        states: states,
        counts: counts,
        selected: _state,
      ),
    );
    if (!mounted || picked == null) return;
    setState(() => _state = picked.isEmpty ? null : picked);
  }

  Future<void> _openNew() async {
    final created = await context.push<Item>('/item-edit');
    if (created == null || !mounted) return;
    await context.push<void>('/item', extra: created);
    if (!mounted) return;
    setState(() {
      _shelf = _load();
    });
  }

  /// One filter chip: the name, and the number of rows under it when it has
  /// one. It shrinks its own label before it lets the row wrap.
  Widget _filterChip({
    required String label,
    required int? count,
    required bool on,
    required VoidCallback onTap,
  }) {
    final palette = kPalette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: BoxDecoration(
          color: on ? palette.tint : palette.surface,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(color: on ? palette.accent : palette.line),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: on ? palette.ink : palette.muted),
            ),
            if (count != null) ...[
              const SizedBox(height: 1),
              Text(
                groupDigits(count),
                style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: on ? palette.accent : palette.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// How the row was tied to the shop's own list, in the list's own words.
  /// «الشركة · العلبة ١٠ شرائط»: what tells two items with one name apart.
  /// Null when the row knows neither, so nothing empty is printed.
  String? _maker(Item item) {
    final parts = <String>[];
    final company = item.company?.trim();
    if (company != null && company.isNotEmpty) parts.add(company);
    if (item.parts > 1) parts.add(partsInBox(item.parts, form: item.form));
    return parts.isEmpty ? null : parts.join(' · ');
  }

  Widget _stateChip(String state) {
    final palette = kPalette;
    final late = state.startsWith('راجع');
    final bg = state == 'مش متطابق'
        ? palette.hot
        : late
            ? palette.warm
            : palette.tint;
    final fg = state == 'مش متطابق'
        ? palette.onHot
        : late
            ? palette.onWarm
            : palette.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Text(state,
          style:
              TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: fg)),
    );
  }

  /// The row's state. ناقص means the item is in نواقص, and nothing else does:
  /// an item he has never touched is not a shortage however near its limit, so
  /// the badge never contradicts the count on the tab above it.
  Widget _badge(Item item, Palette palette, Set<int> moved) {
    late final String label;
    late final Color bg;
    late final Color fg;
    if (item.stripsOnHand < 0) {
      label = 'سالب';
      bg = palette.hot;
      fg = palette.danger;
    } else if (item.stripsOnHand == 0) {
      label = 'خلص';
      bg = palette.hot;
      fg = palette.danger;
    } else if (isShortage(item, moved)) {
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
          style:
              TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg)),
    );
  }

  Widget _tabButton(String label, int index, {String? note}) {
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: on ? FontWeight.w700 : FontWeight.w600,
                  color: on ? palette.ink : palette.muted,
                ),
              ),
              if (note != null)
                Text(
                  note,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 9.5, color: palette.muted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The list of match states, each with the number of rows under it. The empty
/// string clears the filter.
class _StateSheet extends StatelessWidget {
  const _StateSheet({
    required this.states,
    required this.counts,
    required this.selected,
  });

  final List<String> states;
  final Map<String, int> counts;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return SafeArea(
      child: ConstrainedBox(
        // Eight rows plus the header: on a 392-wide phone the whole list has
        // to fit, and scroll if it ever does not.
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.82),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
                child: Text('حالة الصنف',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: palette.ink)),
              ),
              _row(
                  context,
                  'كل الحالات',
                  null,
                  states.fold(0,
                      (int sum, String state) => sum + (counts[state] ?? 0))),
              for (final state in states)
                _row(context, state, state, counts[state] ?? 0),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String? value, int count) {
    final palette = kPalette;
    final on = selected == value;
    return InkWell(
      onTap: () => Navigator.of(context).pop(value ?? ''),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: palette.line)),
        ),
        child: Row(
          children: [
            Text(groupDigits(count),
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: on ? palette.accent : palette.muted)),
            const Spacer(),
            Text(label,
                style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                    color: palette.ink)),
            const SizedBox(width: 10),
            Icon(on ? Icons.check_circle : Icons.circle_outlined,
                size: 16, color: on ? palette.accent : palette.line),
          ],
        ),
      ),
    );
  }
}
