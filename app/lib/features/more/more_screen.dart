import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/revision.dart';
import '../../data/shift_number.dart';
import '../../data/shop_stats.dart';
import '../../theme/tokens.dart';
import '../../widgets/nav.dart';

/// المزيد — page 17. Every screen that does not own a slot in the bottom bar
/// hangs off this list, with the number the pharmacist would ask about next to
/// each one.
class MoreScreen extends ConsumerStatefulWidget {
  const MoreScreen({super.key});

  @override
  ConsumerState<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends ConsumerState<MoreScreen> {
  Future<void> _loadShopName() async {
    final store = ref.read(storeProvider);
    final values = await store.appSettings();
    // The same number home prints, from the same place: the last closed shift
    // plus one. Read here rather than taken from the heavy stats load, so the
    // header can refresh on its own when a shift is closed.
    final shift = await shiftNumberFor(store);
    if (!mounted) return;
    setState(() {
      // The same order home uses, so the two headers never disagree: the
      // shop's own name, then the one typed on the label screen.
      final shopName = (values['shop_name'] ?? '').trim();
      final labelName = (values['label.pharmacy'] ?? '').trim();
      _shop = shopName.isNotEmpty
          ? shopName
          : (labelName.isNotEmpty ? labelName : 'الصيدلية');
      _shift = shift;
    });
  }

  late Future<ShopStats> _stats;

  /// The shop's own name, the one he typed in الإعدادات.
  String _shop = 'الصيدلية';

  /// The shift the shop is on, shown beside the name.
  int _shift = 1;

  @override
  void initState() {
    super.initState();
    _loadShopName();
    _stats = ShopStats.load(ref.read(storeProvider));
    ref.listenManual(headerRevisionProvider, (_, __) {
      if (!mounted) return;
      _loadShopName();
    });
    // The counts he opens this screen to read move when he sells, returns
    // something, or saves an invoice elsewhere. They are read behind the list,
    // which is already on screen.
    ref.listenManual(booksRevisionProvider, (_, __) {
      if (!mounted) return;
      setState(() {
        _stats = ShopStats.load(ref.read(storeProvider));
      });
    });
  }

  /// A count that has not been read yet is not zero. The screen used to print
  /// 0 beside every row until the numbers arrived, which reads as "you have no
  /// shortages and nothing is dead" for the first moment he opens it - a
  /// number that is wrong, not a number that is late.
  String _count(int? value) => value == null ? '—' : '$value';

  String _money(Money? value) => value == null ? '—' : value.grouped;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Scaffold(
      bottomNavigationBar: const AppNavBar(active: 4),
      body: SafeArea(
        child: FutureBuilder<ShopStats>(
          future: _stats,
          builder: (context, snapshot) {
            final stats = snapshot.data;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Row(
                    children: [
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('$_shop · وردية رقم $_shift',
                              style: TextStyle(
                                  fontSize: 12, color: palette.muted)),
                          Text('المزيد',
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
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      _row(
                        icon: Icons.error_rounded,
                        label: 'نواقص الأدوية',
                        value: _count(stats?.shortages),
                        onTap: () => context.go('/shortages'),
                      ),
                      _row(
                        icon: Icons.schedule_rounded,
                        label: 'أصناف تنتهي خلال 90 يوم',
                        value: _count(stats?.expiring),
                        onTap: () => context.go('/expiry'),
                      ),
                      _row(
                        icon: Icons.inventory_2_rounded,
                        label: 'أصناف واقفة',
                        value: _count(stats?.dead),
                        onTap: () => context.go('/dead'),
                      ),
                      _row(
                        icon: Icons.local_shipping_rounded,
                        label: 'الموردون',
                        value: _count(stats?.vendorCount),
                        onTap: () => context.go('/suppliers'),
                      ),
                      _row(
                        icon: Icons.person_rounded,
                        label: 'العملاء',
                        value: _count(stats?.customers),
                        onTap: () => context.go('/customers'),
                      ),
                      _row(
                        icon: Icons.payments_rounded,
                        label: 'الورديات والخزينة',
                        value: _money(stats?.drawer),
                        onTap: () => context.go('/shift'),
                      ),
                      _row(
                        icon: Icons.undo_rounded,
                        label: 'المرتجعات',
                        value: '',
                        onTap: () => context.go('/returns'),
                      ),
                      _row(
                        icon: Icons.insights_rounded,
                        label: 'التقارير والأرباح',
                        value: _money(stats?.profit),
                        onTap: () => context.go('/reports'),
                      ),
                      _row(
                        icon: Icons.inventory_2_rounded,
                        label: 'جرد المخزون',
                        value: '',
                        onTap: () => context.go('/stock-count'),
                      ),
                      _row(
                        icon: Icons.local_fire_department_rounded,
                        label: 'الأصناف اللي بتتحرك',
                        value: '',
                        onTap: () => context.go('/fast-movers'),
                      ),
                      _row(
                        icon: Icons.print_rounded,
                        label: 'إعدادات الطباعة',
                        value: '',
                        onTap: () => context.go('/label'),
                      ),
                      _row(
                        icon: Icons.tune_rounded,
                        label: 'الإعدادات',
                        value: '',
                        onTap: () => context.go('/settings'),
                      ),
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

  Widget _row({
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    final palette = kPalette;
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: palette.line)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: palette.muted),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: palette.ink)),
            ),
            Text(value,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: palette.ink,
                    fontFeatures: const [FontFeature.tabularFigures()])),
            const SizedBox(width: 6),
            Icon(Icons.arrow_back_ios_new_rounded, size: 12, color: palette.muted),
          ],
        ),
      ),
    );
  }
}
