import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/revision.dart';
import '../../data/arabic_counts.dart';
import '../../data/item_search.dart';
import '../../data/scan_lookup.dart';
import '../../widgets/barcode_sheet.dart';
import '../../data/balance_text.dart';
import '../../data/shortages.dart';
import '../../data/stock_value.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/nav.dart';
import '../../widgets/states.dart';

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
  /// The shelf, arriving in pages: the first sixty rows are on screen in
  /// seventeen milliseconds, and the rest fill in behind them without ever
  /// holding up a frame. Fourteen thousand items decoded in one go is what
  /// made this screen take a second to open.
  List<Item> _items = const [];
  Set<int> _moved = const {};
  int _total = 0;
  bool _loading = true;
  int _loadTicket = 0;
  int _tab = 0;

  /// Which of the three state cards is narrowing the shelf, if any.
  int? _card;
  String _query = '';

  /// The search box's own text, so the empty state's button can actually empty
  /// it instead of leaving the words that found nothing on the screen.
  final TextEditingController _searchCtl = TextEditingController();
  Timer? _typing;
  String? _section;
  String? _state;

  /// المخزون opens on what he actually has on the shelf; the catalog holds
  /// every item he could buy, and الكل is how he reaches the rest.
  // The page opens on the whole shelf: an item that ran out is exactly what
  // he needs to see, so nothing is hidden until he asks for a filter.
  bool _all = true;

  /// «اللي عندي» is how the page opens: his shelf, not the 12,000 catalogue
  /// entries he does not carry.
  bool _inStock = true;

  /// Show the deleted items instead of the shelf, so one can be put back.
  bool _deleted = false;

  @override
  void initState() {
    super.initState();
    _loadProgressive();
    // A sale, a return or a purchase moves stock while this screen sits behind
    // them. Only the rows already on the shelf are read again - one query for
    // the same range - so his place in the list does not move.
    ref.listenManual(booksRevisionProvider, (_, __) {
      if (!mounted) return;
      _refreshLoaded();
    });
  }

  /// Reads the rows already loaded, in one page, and swaps them in place.
  Future<void> _refreshLoaded() async {
    final loaded = _items.length;
    if (loaded == 0) return;
    final ticket = _loadTicket;
    final fresh = await ref.read(storeProvider).itemsPage(
          offset: 0,
          limit: loaded,
          inStockOnly: _inStock,
        );
    if (!mounted || ticket != _loadTicket || fresh.isEmpty) return;
    final byId = {for (final item in fresh) item.id: item};
    setState(() {
      _items = [for (final item in _items) byId[item.id] ?? item];
    });
  }

  @override
  void dispose() {
    _searchCtl.dispose();
    _typing?.cancel();
    super.dispose();
  }

  /// Replaces one row in the loaded shelf, keeping his place in the list.
  void _patch(int id, Item fresh) {
    setState(() {
      _items = [
        for (final item in _items)
          if (item.id == id) fresh else item
      ];
    });
  }

  /// The shelf in pages: the first page paints, the rest arrives behind it.
  /// Every page is a separate query and a separate frame, so the screen is
  /// usable from the first one and never blocks on the last.
  Future<void> _loadProgressive() async {
    final ticket = ++_loadTicket;
    final store = ref.read(storeProvider);
    final total = await store.itemsPageCount();
    final first = await store.itemsPage(offset: 0, limit: 60);
    if (!mounted || ticket != _loadTicket) return;
    setState(() {
      _items = first;
      _total = total;
      _loading = false;
    });
    var offset = first.length;
    while (mounted && ticket == _loadTicket && offset < total) {
      final page = await store.itemsPage(offset: offset, limit: 400);
      if (page.isEmpty) break;
      offset += page.length;
      if (!mounted || ticket != _loadTicket) return;
      setState(() {
        _items = [..._items, ...page];
      });
      // Give the frame a chance: a page is 400 rows, and eight pages in a
      // row with no yield is one long block again.
      await Future<void>.delayed(Duration.zero);
    }
    final moved = await store.movedItemIds();
    if (!mounted || ticket != _loadTicket) return;
    setState(() => _moved = moved);
  }

  /// The filters that emptied the list, in his words. Empty when nothing is
  /// filtering and the shelf itself is empty.
  String get _filterWords {
    final bits = <String>[];
    if (_query.trim().isNotEmpty) bits.add('بحث «${_query.trim()}»');
    if (_card == 0) bits.add('خلص');
    if (_card == 1) bits.add('قرب يخلص');
    if (_card == 2) bits.add('قرب ينتهي');
    if (_state != null) bits.add('$_state');
    if (_section != null) bits.add('$_section');
    if (_inStock) bits.add('اللي عندي');
    if (_all) bits.add('الكل');
    if (_tab == 1) bits.add('نواقص');
    if (_tab == 2) bits.add('قرب ينتهي');
    return bits.join(' · ');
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
      if (_inStock && _card == null && _state == null && _section == null) {
        rows = rows.where((item) => item.stockPacks > 0).toList();
      }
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
    if (_card == 0) {
      rows = rows.where((item) => item.stockPacks <= 0).toList();
    } else if (_card == 1) {
      rows = rows
          .where((item) => isShortage(item, moved) && item.stockPacks > 0)
          .toList();
    } else if (_card == 2) {
      rows = rows
          .where((item) =>
              item.stockPacks > 0 && daysToExpiry(item.expiryDate, now) <= 90)
          .toList();
    }
    if (_section != null) {
      rows = rows.where((item) => item.category == _section).toList();
    }
    if (_state != null) {
      rows = rows.where((item) => item.matchState == _state).toList();
    }
    if (_query.trim().isNotEmpty) {
      final q = _query.trim();
      rows = rows.where((item) => itemMatchesQuery(item, q)).toList();
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Scaffold(
      bottomNavigationBar: const AppNavBar(active: 2),
      body: SafeArea(
        child: Builder(
          builder: (context) {
            final all = _items;
            final moved = _moved;
            final now = DateTime.now();
            final rows = _view(all, moved);
            // Worst first, then by name: a list he works down, not a list in
            // whatever order the table returned.
            //
            // Each row's state is worked out once and kept. Asking for it
            // inside the comparator meant a date calculation per comparison —
            // a few hundred thousand of them on his 14,000-item shelf, on the
            // frame, which is the hang he reported when he opened this screen.
            // Sorted once, when the shelf has finished arriving: sorting the
            // list again on every page made the screen work eight times for
            // one open. While the pages are still coming the rows are in the
            // order the query returned them, which is by name.
            if (!_loading) {
              final rankOf = <int, int>{
                for (final item in rows) item.id: _stateRank(item, moved, now)
              };
              final nameOf = <int, String>{
                for (final item in rows) item.id: item.name.toLowerCase()
              };
              rows.sort((a, b) {
                final rank = (rankOf[a.id] ?? 0).compareTo(rankOf[b.id] ?? 0);
                if (rank != 0) return rank;
                return (nameOf[a.id] ?? '').compareTo(nameOf[b.id] ?? '');
              });
            }
            // The figures follow the rows on screen, so they always tie to
            // what he is looking at.
            final value = _loading ? null : stockValue(rows);
            final cost = _loading ? null : stockValue(rows, atCost: true);
            final hasShelf = rows
                .any((item) => (item.shelfLocation ?? '').trim().isNotEmpty);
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
            // E1: the state of the shelf first, then the shelf. The three
            // cards are the three things that need him, and they are filters:
            // the number on a card is the number of rows behind it.
            final empty = <Item>[];
            final aboutToRunOut = <Item>[];
            // خلص is a zero balance, the same thing the red zero on the row
            // means: one concept, one name. قرب يخلص is a shortage that still
            // has stock. Nothing else is called either.
            for (final item in all.where((item) => !item.hidden)) {
              if (item.stockPacks <= 0) {
                empty.add(item);
              } else if (isShortage(item, moved)) {
                aboutToRunOut.add(item);
              }
            }
            // The same line the row draws: the balance it prints is boxes, so
            // «اللي عندي» is what has a box, and «خلص» is what has none. One
            // number, one meaning, on the chip and on the row.
            final inStock = all
                .where((item) => !item.hidden && item.stockPacks > 0)
                .toList();
            final ending = all
                .where((item) =>
                    !item.hidden &&
                    item.stockPacks > 0 &&
                    daysToExpiry(item.expiryDate, now) <= 90)
                .toList();
            // One row per item: something empty and expiring is one thing to
            // fix, not two.
            final seen = <int>{};
            final attention = <Item>[];
            for (final item in [...empty, ...aboutToRunOut, ...ending]) {
              if (seen.add(item.id)) attention.add(item);
            }

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.of(context).maybePop(),
                        borderRadius: BorderRadius.circular(22),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(Icons.arrow_back_ios_new_rounded,
                              size: 16, color: palette.ink),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('المخزون',
                              style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  color: palette.ink)),
                          Text(
                              rows.length == all.length
                                  ? '${kItems.of(_total)} صنف'
                                  : '${kItems.of(_total)} صنف'
                                      ' · الظاهر ${groupDigits(rows.length)}',
                              style: TextStyle(
                                  fontSize: 11, color: palette.muted)),
                        ],
                      ),
                      const Spacer(),
                      InkWell(
                        onTap: _scan,
                        borderRadius: BorderRadius.circular(20),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(Icons.qr_code_scanner_rounded,
                              size: 20, color: palette.accent),
                        ),
                      ),
                      InkWell(
                        onTap: _openNew,
                        borderRadius: BorderRadius.circular(20),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child:
                              Icon(Icons.add_rounded, size: 22, color: palette.accent),
                        ),
                      ),
                      InkWell(
                        onTap: _openStateFilter,
                        borderRadius: BorderRadius.circular(20),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(Icons.more_vert_rounded,
                              size: 18, color: palette.muted),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: TextField(
                    controller: _searchCtl,
                    // Typing must not cost the frame: the shelf is 14,000
                    // items, and filtering it on every keystroke is what
                    // makes the box feel stuck. The text shows at once; the
                    // filter follows when he pauses.
                    onChanged: (v) {
                      _typing?.cancel();
                      _typing = Timer(const Duration(milliseconds: 140), () {
                        if (!mounted) return;
                        setState(() => _query = v);
                      });
                    },
                    style: TextStyle(fontSize: 13.5, color: palette.ink),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'ابحث بالاسم أو الباركود أو الكود',
                      hintStyle: TextStyle(fontSize: 13, color: palette.muted),
                      prefixIcon:
                          Icon(Icons.search_rounded, size: 18, color: palette.muted),
                      suffixIcon: IconButton(
                        onPressed: _openStateFilter,
                        icon: Icon(Icons.filter_list_rounded,
                            size: 18, color: palette.accent),
                        tooltip: 'فلتر',
                      ),
                      filled: true,
                      fillColor: palette.surface,
                      contentPadding: const EdgeInsets.symmetric(vertical: 13),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                            color: palette.line.withValues(alpha: 0.7)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                            color: palette.line.withValues(alpha: 0.7)),
                      ),
                    ),
                  ),
                ),
                // One chip row: the whole shelf and the three states that need
                // him. The number on a chip is the number of rows behind it,
                // and the shop's own categories live in the ⋮ sheet so there is
                // only ever one row of chips.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: _f2Chip(
                          'اللي عندي',
                          inStock.length,
                          palette.accent,
                          _inStock &&
                              _card == null &&
                              _state == null &&
                              _section == null,
                          onTap: () => setState(() {
                            _inStock = true;
                            _card = null;
                            _state = null;
                            _section = null;
                          }),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _f2Chip(
                          'الكل',
                          all.where((i) => !i.hidden).length,
                          palette.ink,
                          !_inStock &&
                              _card == null &&
                              _state == null &&
                              _section == null,
                          onTap: () => setState(() {
                            _inStock = false;
                            _card = null;
                            _state = null;
                            _section = null;
                          }),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _f2Chip(
                          'خلص',
                          empty.length,
                          palette.danger,
                          _card == 0,
                          onTap: () => setState(() {
                            _inStock = false;
                            _card = _card == 0 ? null : 0;
                          }),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _f2Chip(
                          'قرب يخلص',
                          aboutToRunOut.length,
                          const Color(0xFF9A6200),
                          _card == 1,
                          onTap: () =>
                              setState(() => _card = _card == 1 ? null : 1),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _f2Chip(
                          'بينتهي',
                          ending.length,
                          palette.accent,
                          _card == 2,
                          onTap: () =>
                              setState(() => _card = _card == 2 ? null : 2),
                        ),
                      ),
                    ],
                  ),
                ),
                // The shelf is showing part of itself: say which part, and
                // put the whole shelf one tap away.
                if (!_loading && rows.isNotEmpty && _filterWords.isNotEmpty)
                  FilterLine(
                    label: _filterWords,
                    count: kItems.of(rows.length),
                    onClear: () {
                      _searchCtl.clear();
                      setState(() {
                        _query = '';
                      });
                    },
                  ),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: palette.tonal,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(12)),
                  ),
                  child: Row(
                    children: [
                      Expanded(flex: 5, child: _th('الصنف')),
                      Expanded(flex: 2, child: _th('الرصيد')),
                      Expanded(flex: 2, child: _th('العلبة')),
                      if (hasShelf) Expanded(flex: 2, child: _th('الرف')),
                      const SizedBox(width: 22),
                    ],
                  ),
                ),
                Expanded(
                  child: _loading && rows.isEmpty
                      // The shelf opens on its own shape, not on a white page
                      // that fills a moment later.
                      ? const ListSkeleton(rows: 8, height: 58)
                      : rows.isEmpty && !_loading
                      ? EmptyState(
                          icon: Icons.inventory_2_rounded,
                          title: _query.trim().isEmpty
                              ? 'مفيش أصناف هنا'
                              : 'مفيش نتايج عن «${_query.trim()}»',
                          // The filter that emptied the list, in his words,
                          // and one button that puts it back.
                          reason: _filterWords,
                          actionLabel:
                              _filterWords.isEmpty ? 'امسح البحث' : 'امسح الفلتر',
                          onAction: () {
                            setState(() {
                              _query = '';
                              _searchCtl.clear();
                              _card = null;
                              _state = null;
                              _section = null;
                              _inStock = false;
                              _all = false;
                            });
                            _loadProgressive();
                          },
                        )
                      : ListView.separated(
                          // The last item has to be able to scroll clear of
                          // the bar, or the list looks broken at the bottom.
                          padding: const EdgeInsets.only(bottom: 84),
                          itemCount: rows.length,
                          separatorBuilder: (_, __) =>
                              Divider(height: 1, color: palette.line),
                          itemBuilder: (context, i) {
                            final item = rows[i];
                            final balance = balanceText(item);
                            final shelf = (item.shelfLocation ?? '').trim();
                            final out =
                                balance.negative || item.stockPacks <= 0;
                            return RepaintBoundary(
                                child: InkWell(
                              // Everything the three dots held lives here now:
                              // a row carries one chevron, and no function left
                              // with the dots.
                              onLongPress: () => _rowActions(item),
                              onTap: () async {
                                final saved = await context.push<Item>('/item',
                                    extra: item);
                                if (saved == null) return;
                                // One row changed, so one row is re-read: the
                                // shelf is 14,000 items, and reloading all of
                                // it after every edit both costs a second and
                                // throws him back to the top of the list he
                                // was standing in.
                                final fresh = await ref
                                    .read(storeProvider)
                                    .itemById(saved.id);
                                if (!mounted) return;
                                setState(() {
                                  _patch(saved.id, fresh ?? saved);
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 24, vertical: 11),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 5,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                // A Latin name cut from the
                                                // left loses the part that
                                                // identifies it; it wraps to
                                                // two lines and cuts the end.
                                                child: Text(item.name,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    textDirection:
                                                        TextDirection.ltr,
                                                    textAlign: TextAlign.start,
                                                    style: TextStyle(
                                                        fontSize: 12.5,
                                                        fontWeight:
                                                            FontWeight.w500,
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
                                          // sits under the name so he can tell
                                          // them apart without opening either.
                                          if (_underName(item).isNotEmpty)
                                            Text(_underName(item),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    fontSize: 10.5,
                                                    color: palette.muted)),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      // The balance, and under it what the row
                                      // is: خلص، قرب يخلص، ينتهي ٠٣/٢٧، تمام.
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(balance.main,
                                              textAlign: TextAlign.center,
                                              textDirection: TextDirection.ltr,
                                              style: TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: out
                                                      ? palette.danger
                                                      : palette.ink)),
                                          const SizedBox(height: 1),
                                          Text(_stateWord(item, moved, now).$1,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
                                                  color: _stateWord(
                                                          item, moved, now)
                                                      .$2)),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(item.salesPrice.grouped,
                                          textAlign: TextAlign.center,
                                          textDirection: TextDirection.ltr,
                                          style: TextStyle(
                                              fontSize: 11.5,
                                              color: palette.muted)),
                                    ),
                                    if (hasShelf)
                                      Expanded(
                                        flex: 2,
                                        child: Text(shelf.isEmpty ? '—' : shelf,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                                fontSize: 11.5,
                                                color: palette.muted)),
                                      ),
                                    // One chevron, pointing into the page:
                                    // the row opens the item. The three
                                    // actions are on a long press.
                                    Icon(Icons.chevron_left_rounded,
                                        size: 18, color: palette.muted),
                                  ],
                                ),
                              ),
                            ));
                          },
                        ),
                ),
                // The footer describes the filter, not the screen: «الظاهر» is
                // what he can see, and the money is what the whole filter
                // comes to.
                Container(
                  color: palette.surface,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Row(
                    children: [
                      Text(
                          rows.length == all.length
                              ? kItems.of(_total)
                              : '${kItems.of(rows.length)} في الفلتر',
                          style:
                              TextStyle(fontSize: 11.5, color: palette.muted)),
                      const Spacer(),
                      Text('جملتهم ${value?.grouped ?? '—'} $kCurrency',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: palette.ink)),
                      const SizedBox(width: 10),
                      Text('تكلفة ${cost?.grouped ?? '—'} $kCurrency',
                          textDirection: TextDirection.ltr,
                          style:
                              TextStyle(fontSize: 10.5, color: palette.muted)),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Everything that narrows the list, in one sheet: the item states, the
  /// shop's own categories, and the deleted rows. One chip row on the page,
  /// everything else behind the filter icon.
  Future<void> _openStateFilter() async {
    final all = _items;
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
    final sections = <String, int>{};
    for (final item in all.where((i) => !i.hidden)) {
      final name = item.category;
      if (name == null || name.isEmpty) continue;
      sections[name] = (sections[name] ?? 0) + 1;
    }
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
        sections: sections,
        section: _section,
        deletedCount: all.where((item) => item.hidden).length,
        deleted: _deleted,
      ),
    );
    if (!mounted || picked == null) return;
    setState(() {
      if (picked.startsWith('state:')) {
        final value = picked.substring(6);
        _state = value.isEmpty ? null : value;
      } else if (picked.startsWith('section:')) {
        final value = picked.substring(8);
        _section = value.isEmpty ? null : value;
      } else if (picked == 'deleted:on') {
        _deleted = true;
      } else if (picked == 'deleted:off') {
        _deleted = false;
      }
    });
  }

  /// A barcode off the box, scanned from this screen: the same box he types
  /// into takes the number, and the scan finds the item the same way the sale
  /// screen does.
  Future<void> _scan() async {
    final code = await scanBarcode(context);
    if (code == null || code.isEmpty || !mounted) return;
    final item = await itemForScan(ref.read(storeProvider), code);
    if (!mounted) return;
    if (item == null) {
      // The empty state under the list says it, with the code in the box and a
      // button that clears it. A second copy in a bar was saying it twice.
      _searchCtl.text = code;
      setState(() => _query = code);
      return;
    }
    await context.push<void>('/item', extra: item);
    if (!mounted) return;
    _loadProgressive();
  }

  Future<void> _openNew() async {
    final created = await context.push<Item>('/item-edit');
    if (created == null || !mounted) return;
    await context.push<void>('/item', extra: created);
    if (!mounted) return;
    _loadProgressive();
  }

  /// The row's own menu, on a long press: everything he can do to this item
  /// without leaving the page. The three dots are gone from the row - one
  /// chevron is all a row wears now - so this is where those functions live.
  Future<void> _rowActions(Item item) async {
    final palette = kPalette;
    final what = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: palette.surface,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.open_in_new_rounded, size: 20, color: palette.ink),
              title: const Text('افتح الصنف'),
              onTap: () => Navigator.of(sheet).pop('open'),
            ),
            ListTile(
              leading: Icon(Icons.edit_rounded, size: 20, color: palette.ink),
              title: const Text('عدّل الصنف'),
              onTap: () => Navigator.of(sheet).pop('edit'),
            ),
            ListTile(
              leading: Icon(Icons.history_rounded, size: 20, color: palette.ink),
              title: const Text('حركة الصنف'),
              onTap: () => Navigator.of(sheet).pop('history'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || what == null) return;
    switch (what) {
      case 'open':
        await context.push<Item>('/item', extra: item);
      case 'edit':
        await context.push<Item>('/item-edit', extra: item);
      case 'history':
        await context.push<void>('/item-history', extra: item);
    }
    if (!mounted) return;
    _loadProgressive();
  }

  /// One filter chip: the name, and the number of rows under it when it has
  /// one. It shrinks its own label before it lets the row wrap.
  /// The two things that tell two same-name boxes apart: the company and the
  /// barcode. One muted line under the name, so the row stays one row.
  String _underName(Item item) {
    final parts = <String>[];
    final company = (item.company ?? '').trim();
    if (company.isNotEmpty) parts.add(company);
    if (item.barcodes.isNotEmpty) {
      parts.add(item.barcodes.length == 1
          ? item.barcodes.first
          : '${item.barcodes.first} +${item.barcodes.length - 1}');
    }
    return parts.join(' · ');
  }

  /// What the row is, in one word, and the colour it wears.
  (String, Color) _stateWord(Item item, Set<int> moved, DateTime now) {
    final palette = kPalette;
    if (item.stockPacks <= 0) return ('خلص', palette.danger);
    if (isShortage(item, moved)) {
      return ('قرب يخلص', palette.warn);
    }
    final days = daysToExpiry(item.expiryDate, now);
    if (days <= 90) {
      final date = item.expiryDate ?? '';
      final month = date.length >= 7 ? date.substring(5, 7) : '';
      final year = date.length >= 4 ? date.substring(2, 4) : '';
      return ('ينتهي $month/$year', palette.warn);
    }
    return ('تمام', palette.muted);
  }

  /// The order the list works down: what he can still act on first — low and
  /// expiring — then the rest of the stock by name, and the zeros last, so a
  /// catalogue of 14,000 entries does not open on a wall of items he does not
  /// carry.
  int _stateRank(Item item, Set<int> moved, DateTime now) {
    if (item.stockPacks <= 0) return 3;
    if (isShortage(item, moved)) return 0;
    if (daysToExpiry(item.expiryDate, now) <= 90) return 1;
    return 2;
  }

  Widget _th(String label) => Text(label,
      textAlign: TextAlign.center,
      style: TextStyle(
          fontSize: 10.5, fontWeight: FontWeight.w600, color: kPalette.muted));

  /// A row that needs him: the state is on the edge of the card, the shelf and
  /// the price under the name, and the one thing he can do about it is the +.
  Widget _attentionCard(Item item, Set<int> moved) {
    final palette = kPalette;
    final now = DateTime.now();
    final isOut = isShortage(item, moved) && item.stockPacks <= 0;
    final ending = daysToExpiry(item.expiryDate, now) <= 90;
    final edge = isOut ? palette.danger : palette.warn;
    final bg = isOut ? palette.hot : palette.warm;
    final state = isOut
        ? 'الرصيد خلص'
        : ending
            ? 'قرب ينتهي'
            : 'الرصيد ${balanceText(item).main}';
    final shelf = (item.shelfLocation ?? '').trim();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: palette.line.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 64,
            decoration: BoxDecoration(
              color: edge,
              borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(Radii.card)),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: palette.ink)),
                  const SizedBox(height: 2),
                  Text(
                      [
                        'علبة ${item.salesPrice.grouped}',
                        if ((item.company ?? '').trim().isNotEmpty)
                          item.company!.trim(),
                        if (shelf.isNotEmpty) 'الرف $shelf',
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: palette.muted)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(Radii.pill),
                        ),
                        child: Text(state,
                            style: TextStyle(fontSize: 10.5, color: edge)),
                      ),
                      if (isOut && ending)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: palette.warm,
                            borderRadius: BorderRadius.circular(Radii.pill),
                          ),
                          child: Text('قرب ينتهي',
                              style: TextStyle(
                                  fontSize: 10.5, color: palette.warn)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          InkWell(
            onTap: () async {
              final saved = await context.push<Item>('/item', extra: item);
              if (saved == null) return;
              final fresh = await ref.read(storeProvider).itemById(saved.id);
              if (!mounted) return;
              _patch(saved.id, fresh ?? saved);
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 34,
              height: 34,
              margin: const EdgeInsets.only(left: 8),
              decoration: BoxDecoration(
                color: palette.tint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.add_rounded, size: 18, color: palette.accent),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
    );
  }

  /// A card that says how many items are in a state and filters to them.
  /// One chip in the single row: the name and the number behind it, filled
  /// when it is the filter in force.
  Widget _f2Chip(String label, int count, Color color, bool on,
      {required VoidCallback onTap}) {
    final palette = kPalette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: on ? palette.accent : palette.surface,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: on ? null : Border.all(color: palette.line),
        ),
        // The name over the number: five chips fit one row on his phone only
        // if each one is two short lines instead of one long one.
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: on ? palette.onAccent : color)),
            const SizedBox(height: 1),
            Text(groupDigits(count),
                textDirection: TextDirection.ltr,
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: on ? palette.onAccent : palette.muted)),
          ],
        ),
      ),
    );
  }

  Widget _stateCard(String label, int value, Color fg, Color bg, bool on,
      {required VoidCallback onTap}) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.card),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(Radii.card),
            border: on ? Border.all(color: fg, width: 1.4) : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(groupDigits(value),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800, color: fg)),
              Text(label, style: TextStyle(fontSize: 11, color: fg)),
            ],
          ),
        ),
      ),
    );
  }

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
}

/// Everything that narrows the shelf, in one sheet: the item states, the
/// shop's own categories, and the deleted rows. A tap comes back as a prefixed
/// string so one sheet can carry all three.
class _StateSheet extends StatelessWidget {
  const _StateSheet({
    required this.states,
    required this.counts,
    required this.selected,
    required this.sections,
    required this.section,
    required this.deletedCount,
    required this.deleted,
  });

  final List<String> states;
  final Map<String, int> counts;
  final String? selected;
  final Map<String, int> sections;
  final String? section;
  final int deletedCount;
  final bool deleted;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.82),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _head(palette, 'حالة الصنف'),
              _row(
                  context,
                  'كل الحالات',
                  'state:',
                  states.fold(
                      0, (int sum, String state) => sum + (counts[state] ?? 0)),
                  selected == null),
              for (final state in states)
                _row(context, state, 'state:$state', counts[state] ?? 0,
                    selected == state),
              if (sections.isNotEmpty) _head(palette, 'الأقسام'),
              if (sections.isNotEmpty)
                _row(context, 'كل الأقسام', 'section:',
                    sections.values.fold(0, (a, b) => a + b), section == null),
              for (final entry in sections.entries)
                _row(context, entry.key, 'section:${entry.key}', entry.value,
                    section == entry.key),
              _head(palette, 'المحذوفة'),
              _row(
                  context,
                  deleted ? 'إخفاء المحذوفة' : 'اعرض المحذوفة',
                  deleted ? 'deleted:off' : 'deleted:on',
                  deletedCount,
                  deleted),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _head(Palette palette, String title) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
        child: Text(title,
            textAlign: TextAlign.end,
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: palette.ink)),
      );

  Widget _row(
      BuildContext context, String label, String value, int count, bool on) {
    final palette = kPalette;
    return InkWell(
      onTap: () => Navigator.of(context).pop(value),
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
            Icon(on ? Icons.check_circle_rounded : Icons.circle_rounded,
                size: 16, color: on ? palette.accent : palette.line),
          ],
        ),
      ),
    );
  }
}
