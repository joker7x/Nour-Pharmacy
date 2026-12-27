import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/arabic_counts.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart' show daysToExpiry;
import '../../widgets/sub_page.dart';
import '../../widgets/states.dart';
import 'discount_sheet.dart';

/// أصناف بتنتهي قريب — page 12. The shelf by expiry date, the nearest first,
/// with the one action that moves stock: a discount on the near ones.
class ExpiryScreen extends ConsumerStatefulWidget {
  const ExpiryScreen({super.key});

  @override
  ConsumerState<ExpiryScreen> createState() => _ExpiryScreenState();
}

class _ExpiryScreenState extends ConsumerState<ExpiryScreen> {
  late Future<List<Item>> _items;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _items = ref.read(storeProvider).allItems();
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final now = DateTime.now();
    return FutureBuilder<List<Item>>(
      future: _items,
      builder: (context, snapshot) {
        final all = snapshot.data ?? const <Item>[];
        final dated = all
            .where((item) => item.expiryDate.isNotEmpty && item.stockPacks > 0)
            .toList()
          ..sort((a, b) =>
              daysToExpiry(a.expiryDate, now).compareTo(daysToExpiry(b.expiryDate, now)));
        final soon = dated.where((item) {
          final days = daysToExpiry(item.expiryDate, now);
          return days >= 0 && days <= 90;
        }).toList();
        final month = soon
            .where((item) => daysToExpiry(item.expiryDate, now) <= 30)
            .toList();
        final gone = dated
            .where((item) => daysToExpiry(item.expiryDate, now) < 0)
            .toList();
        final rows = switch (_tab) {
          1 => month,
          2 => gone,
          _ => soon,
        };
        final packs = soon.fold(0, (int sum, Item item) => sum + item.stockPacks);
        final value = soon.fold(
            Money.zero,
            (Money sum, Item item) =>
                sum + item.salesPrice.times(item.stockPacks));

        return SubPage(
          title: '${kItems.of(soon.length)} · ${kBoxes.of(packs)} · ${value.grouped}',
          subtitle: 'أصناف بتنتهي قريب',
          actionIcon: Icons.filter_list_rounded,
          tabs: [
            'خلال 90 يوم ${soon.length}',
            'خلال 30 يوم ${month.length}',
            'منتهية ${gone.length}',
          ],
          tab: _tab,
          onTab: (value) => setState(() => _tab = value),
          body: rows.isEmpty
              ? EmptyState(
                  icon: Icons.event_busy_rounded,
                  title: 'مفيش أصناف في الفترة دي',
                  reason: const ['خلال 90 يوم', 'خلال 30 يوم', 'منتهية'][_tab],
                  actionLabel: _tab == 0 ? null : 'خلال 90 يوم',
                  onAction: _tab == 0 ? null : () => setState(() => _tab = 0),
                )
              : ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: rows.length,
                  itemBuilder: (context, index) {
                    final item = rows[index];
                    final days = daysToExpiry(item.expiryDate, now);
                    return ListRow(
                      title: item.name,
                      subtitle:
                          '${kBoxes.of(item.stockPacks)} · ${_shortDate(item.expiryDate)}',
                      value: days < 0 ? 'منتهي' : '$days يوم',
                      // The page and the tab already say the window: anything
                      // listed inside it is near, so the badge never says
                      // «بعيد» on a page headed «بتتنهي قريب».
                      tag: MiniTag('قريب',
                          tone: days <= 30 ? TagTone.warm : TagTone.neutral),
                    );
                  },
                ),
          footer: PageAction(
            label: 'خصم على القريب · ${kItems.of(soon.length)}',
            icon: Icons.sell_rounded,
            onPressed: soon.isEmpty
                ? null
                : () => showDiscountSheet(
                      context,
                      ref,
                      items: soon,
                      title: 'خصم على أصناف قريبة الانتهاء',
                    ),
          ),
        );
      },
    );
  }

  String _shortDate(String iso) {
    final parts = iso.split('-');
    if (parts.length >= 3) return '${parts[2]}/${parts[1]}/${parts[0]}';
    return iso;
  }
}
