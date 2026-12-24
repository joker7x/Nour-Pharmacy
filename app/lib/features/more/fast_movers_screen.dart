import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/arabic_counts.dart';
import '../../data/providers.dart';
import '../../data/sales_ranking.dart';
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';

/// الأصناف اللي بتتحرك — what his own till sold, most moved first.
///
/// Not a report: a list he can act on. Each row says how much of the item left
/// the shelf in the period, and how much is on the shelf now, so the next
/// order writes itself.
class FastMoversScreen extends ConsumerStatefulWidget {
  const FastMoversScreen({super.key});

  @override
  ConsumerState<FastMoversScreen> createState() => _FastMoversScreenState();
}

class _FastMoversScreenState extends ConsumerState<FastMoversScreen> {
  static const _periods = [7, 30, 90];
  int _days = 30;
  bool _loading = true;
  List<SoldItem> _ranked = const [];
  Map<int, int> _onShelf = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final store = ref.read(storeProvider);
    final today = DateTime.now();
    final from = today.subtract(Duration(days: _days - 1));
    final tickets = await store.ticketsBetween(_date(from), _date(today));
    final ranked = rankBySales(tickets, limit: 40);
    final shelf = <int, int>{};
    for (final row in ranked) {
      final item = await store.itemById(row.itemId);
      if (item != null) shelf[row.itemId] = item.stockPacks;
    }
    if (!mounted) return;
    setState(() {
      _ranked = ranked;
      _onShelf = shelf;
      _loading = false;
    });
  }

  static String _date(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return SubPage(
      title: 'الأصناف اللي بتتحرك',
      subtitle: _loading
          ? 'بيقرا المبيعات'
          : 'آخر ${kDays.of(_days)} · ${kItems.of(_ranked.length)}',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                for (final days in _periods)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: InkWell(
                      onTap: days == _days
                          ? null
                          : () {
                              setState(() => _days = days);
                              _load();
                            },
                      borderRadius: BorderRadius.circular(Radii.pill),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: days == _days
                              ? palette.tint
                              : palette.surface,
                          borderRadius: BorderRadius.circular(Radii.pill),
                          border: Border.all(
                              color:
                                  days == _days ? palette.accent : palette.line),
                        ),
                        child: Text('$days يوم',
                            style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: days == _days
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: days == _days
                                    ? palette.accent
                                    : palette.ink)),
                      ),
                    ),
                  ),
                const Spacer(),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                : _ranked.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'مفيش مبيعات في الفترة دي.',
                            textAlign: TextAlign.end,
                            style:
                                TextStyle(fontSize: 13, color: palette.muted),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: _ranked.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final row = _ranked[index];
                          final shelf = _onShelf[row.itemId] ?? 0;
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: palette.surface,
                              borderRadius: BorderRadius.circular(Radii.card),
                              border: Border.all(color: palette.line),
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 26,
                                  child: Text('${index + 1}',
                                      style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: palette.muted)),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.end,
                                    children: [
                                      Text(row.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.end,
                                          style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                              color: palette.ink)),
                                      Text('الرف: $shelf علبة',
                                          style: TextStyle(
                                              fontSize: 11.5,
                                              color: shelf == 0
                                                  ? palette.hot
                                                  : palette.muted)),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                // The number the list is sorted by comes
                                // first and biggest, and the boxes are under
                                // it: a row that shows 9 above 12 reads as a
                                // broken sort even when it is right.
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('${row.strips} شريط',
                                        style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: palette.ink)),
                                    Text(row.counted,
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: palette.muted)),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
