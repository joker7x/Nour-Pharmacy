import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/shop_stats.dart';
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';

/// العملاء — page 14. A record of who buys, not a ledger of who owes: every
/// sale is cash, so there is no balance and no account to settle.
class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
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
    return FutureBuilder<ShopStats>(
      future: _stats,
      builder: (context, snapshot) {
        final stats = snapshot.data;
        final all = stats?.customerRows() ??
            const <({String name, String phone, Money total, DateTime? last, int visits})>[];
        final today = all.where((row) {
          final last = row.last;
          if (last == null) return false;
          final now = DateTime.now();
          return last.year == now.year &&
              last.month == now.month &&
              last.day == now.day;
        }).length;
        var rows = all;
        if (_tab == 1) {
          final now = DateTime.now();
          rows = all.where((row) {
            final last = row.last;
            return last != null &&
                last.year == now.year &&
                last.month == now.month &&
                last.day == now.day;
          }).toList();
        }

        return SubPage(
          title: '${all.length} عميل · $today زاروا الشهر',
          subtitle: 'العملاء',
          actionIcon: Icons.add,
          onAction: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('العميل بيتسجل مع الفاتورة في نقطة البيع')),
          ),
          tabs: [
            'الكل ${all.length}',
            'النهاردة $today',
            'الأكثر شراءً',
          ],
          tab: _tab,
          onTab: (value) => setState(() => _tab = value),
          body: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Text(
                  'سجل مش أرصدة · كل بيع كاش، مفيش آجل ولا حساب مفتوح.',
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 11.5, color: palette.muted),
                ),
              ),
              Expanded(
                child: rows.isEmpty
                    ? Center(
                        child: Text('مفيش عملاء مسجلين لسه',
                            style: TextStyle(
                                fontSize: 14, color: palette.muted)))
                    : ListView.builder(
                        padding: EdgeInsets.zero,
                        itemCount: rows.length,
                        itemBuilder: (context, index) {
                          final row = rows[index];
                          final last = row.last;
                          final when = last == null
                              ? '—'
                              : '${last.day.toString().padLeft(2, '0')}/${last.month.toString().padLeft(2, '0')}';
                          return ListRow(
                            title: row.name,
                            subtitle: row.phone.isEmpty
                                ? 'آخر زيارة $when'
                                : '${row.phone} · آخر زيارة $when',
                            value: row.total.grouped,
                            caption: 'إجمالي الشراء',
                          );
                        },
                      ),
              ),
            ],
          ),
          footer: PageAction(
            label: 'عميل جديد',
            icon: Icons.add,
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('العميل بيتسجل مع الفاتورة في نقطة البيع')),
            ),
          ),
        );
      },
    );
  }
}
