import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/shop_stats.dart';
import '../../data/arabic_counts.dart';
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';
import '../../widgets/states.dart';
import 'discount_sheet.dart';

/// أصناف واقفة — page 13. Stock that has not moved in three months, with the
/// money tied up in it, and a discount to move it.
class DeadScreen extends ConsumerStatefulWidget {
  const DeadScreen({super.key});

  @override
  ConsumerState<DeadScreen> createState() => _DeadScreenState();
}

class _DeadScreenState extends ConsumerState<DeadScreen> {
  late Future<ShopStats> _stats;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _stats = ShopStats.load(ref.read(storeProvider));
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final now = DateTime.now();
    return FutureBuilder<ShopStats>(
      future: _stats,
      builder: (context, snapshot) {
        final stats = snapshot.data;
        var rows = stats?.deadItems(now) ??
            const <({Item item, DateTime? lastSale, int days})>[];
        if (_tab == 1) {
          rows = rows.where((row) => row.days >= 120).toList();
        } else if (_tab == 2) {
          rows = [...rows]..sort((a, b) => _value(b.item).piasters.compareTo(_value(a.item).piasters));
        }
        final total = (stats?.deadItems(now) ??
                const <({Item item, DateTime? lastSale, int days})>[])
            .fold(Money.zero, (Money sum, row) => sum + _value(row.item));

        return SubPage(
          title: '${kItems.of(stats?.dead ?? 0)} · ${total.grouped} واقف',
          subtitle: 'أصناف واقفة',
          actionIcon: Icons.sort,
          tabs: [
            'الكل ${stats?.dead ?? 0}',
            'فوق 90 يوم',
            'أعلى قيمة',
          ],
          tab: _tab,
          onTab: (value) => setState(() => _tab = value),
          body: rows.isEmpty
              ? EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'مفيش أصناف واقفة',
                  reason: const ['الكل', 'فوق 90 يوم', 'أعلى قيمة'][_tab],
                  actionLabel: _tab == 0 ? null : 'الكل',
                  onAction: _tab == 0 ? null : () => setState(() => _tab = 0),
                )
              : ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: rows.length,
                  itemBuilder: (context, index) {
                    final row = rows[index];
                    final last = row.lastSale;
                    // A sentinel day count tells him nothing: an item that
                    // never sold says so in words, and the rest say how long.
                    final when = last == null
                        ? 'متباعش خالص'
                        : 'آخر بيع ${last.day.toString().padLeft(2, '0')}/${last.month.toString().padLeft(2, '0')} · ${kDays.of(row.days)}';
                    return ListRow(
                      title: row.item.name,
                      subtitle:
                          '$when · ${kBoxes.of(row.item.stockPacks)}',
                      value: _value(row.item).grouped,
                      caption: 'واقف',
                    );
                  },
                ),
          footer: PageAction(
            label: 'تخفيض على ${kItems.of(rows.length)}',
            icon: Icons.sell_outlined,
            onPressed: rows.isEmpty
                ? null
                : () => showDiscountSheet(
                      context,
                      ref,
                      items: rows.map((row) => row.item).toList(),
                      title: 'تخفيض على الأصناف الواقفة',
                    ),
          ),
        );
      },
    );
  }

  Money _value(Item item) => item.salesPrice.times(item.stockPacks);
}
