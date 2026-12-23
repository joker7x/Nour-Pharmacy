import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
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
    final values = await ref.read(storeProvider).appSettings();
    if (!mounted) return;
    setState(() => _shop = values['shop_name'] ?? 'صيدلية النور');
  }

  late Future<ShopStats> _stats;

  /// The shop's own name, the one he typed in الإعدادات.
  String _shop = 'صيدلية النور';

  @override
  void initState() {
    super.initState();
    _loadShopName();
    _stats = ShopStats.load(ref.read(storeProvider));
  }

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
                          Text('$_shop · وردية رقم ${stats?.shiftNumber ?? 1}',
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
                        icon: Icons.error_outline,
                        label: 'نواقص الأدوية',
                        value: '${stats?.shortages ?? 0}',
                        onTap: () => context.go('/shortages'),
                      ),
                      _row(
                        icon: Icons.schedule,
                        label: 'أصناف قاربت على الانتهاء',
                        value: '${stats?.expiring ?? 0}',
                        onTap: () => context.go('/expiry'),
                      ),
                      _row(
                        icon: Icons.inventory_2_outlined,
                        label: 'أصناف واقفة',
                        value: '${stats?.dead ?? 0}',
                        onTap: () => context.go('/dead'),
                      ),
                      _row(
                        icon: Icons.local_shipping_outlined,
                        label: 'الموردون',
                        value: '${stats?.vendorCount ?? 0}',
                        onTap: () => context.go('/suppliers'),
                      ),
                      _row(
                        icon: Icons.person_outline,
                        label: 'العملاء',
                        value: '${stats?.customers ?? 0}',
                        onTap: () => context.go('/customers'),
                      ),
                      _row(
                        icon: Icons.payments_outlined,
                        label: 'الورديات والخزينة',
                        value: (stats?.drawer ?? Money.zero).grouped,
                        onTap: () => context.go('/shift'),
                      ),
                      _row(
                        icon: Icons.undo,
                        label: 'المرتجعات',
                        value: '',
                        onTap: () => context.go('/returns'),
                      ),
                      _row(
                        icon: Icons.insights,
                        label: 'التقارير والأرباح',
                        value: (stats?.profit ?? Money.zero).grouped,
                        onTap: () => context.go('/reports'),
                      ),
                      _row(
                        icon: Icons.inventory_2_outlined,
                        label: 'جرد المخزون',
                        value: '',
                        onTap: () => context.go('/stock-count'),
                      ),
                      _row(
                        icon: Icons.local_fire_department_outlined,
                        label: 'الأصناف اللي بتتحرك',
                        value: '',
                        onTap: () => context.go('/fast-movers'),
                      ),
                      _row(
                        icon: Icons.print,
                        label: 'إعدادات الطباعة',
                        value: '',
                        onTap: () => context.go('/label'),
                      ),
                      _row(
                        icon: Icons.tune,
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
            Icon(Icons.arrow_back_ios_new, size: 12, color: palette.muted),
          ],
        ),
      ),
    );
  }
}
