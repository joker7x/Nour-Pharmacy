import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/arabic_counts.dart';
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';

/// نواقص الأدوية — page 09. Every item under its order limit, worst first, and
/// one way out of the screen: order from the supplier.
class ShortagesScreen extends ConsumerStatefulWidget {
  const ShortagesScreen({super.key});

  @override
  ConsumerState<ShortagesScreen> createState() => _ShortagesScreenState();
}

class _ShortagesScreenState extends ConsumerState<ShortagesScreen> {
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
    return FutureBuilder<List<Item>>(
      future: _items,
      builder: (context, snapshot) {
        final all = snapshot.data ?? const <Item>[];
        final short = all.where((item) => item.isBelowMin).toList()
          ..sort((a, b) => _deficit(a).compareTo(_deficit(b)));
        final gone = short.where((item) => item.stripsOnHand <= 0).length;
        final important =
            short.where((item) => -_deficit(item) >= 6).length;
        final rows = switch (_tab) {
          1 => short.where((item) => item.stripsOnHand <= 0).toList(),
          2 => short.where((item) => -_deficit(item) >= 6).toList(),
          _ => short,
        };

        return SubPage(
          title: '${kItems.of(short.length)} تحت حد الطلب',
          subtitle: 'نواقص الأدوية',
          actionIcon: Icons.local_shipping_outlined,
          onAction: () => context.go('/purchase'),
          tabs: [
            'الكل ${short.length}',
            'خلص $gone',
            'مهم $important',
          ],
          tab: _tab,
          onTab: (value) => setState(() => _tab = value),
          body: rows.isEmpty
              ? Center(
                  child: Text('مفيش أصناف تحت الحد',
                      style: TextStyle(fontSize: 14, color: palette.muted)),
                )
              : ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: rows.length,
                  itemBuilder: (context, index) {
                    final item = rows[index];
                    final gone = item.stripsOnHand <= 0;
                    return ListRow(
                      title: item.name,
                      subtitle:
                          '${kBoxes.of(item.stockPacks)} · الحد ${item.minStockAlert}',
                      value: '${_deficit(item)}',
                      tag: MiniTag(gone ? 'خلص' : 'ناقص'),
                      onTap: () => context.go('/inventory'),
                    );
                  },
                ),
          footer: PageAction(
            label: 'طلب من المورد · ${short.length} صنف',
            icon: Icons.local_shipping_outlined,
            onPressed: short.isEmpty ? null : () => context.go('/purchase'),
          ),
        );
      },
    );
  }

  int _deficit(Item item) => item.stripsOnHand - item.minStockAlert * item.parts;
}
