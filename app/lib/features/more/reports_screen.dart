import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart' show arabicDate, invoicesWord, todayKey;
import '../../widgets/sub_page.dart';

/// التقارير والأرباح — page 15. Sales, cost, returns and the profit left
/// between them, for today, the week or the month.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _Report {
  const _Report({required this.totals, required this.expenses});
  final DayTotals totals;
  final Money expenses;
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  late Future<_Report> _totals;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _totals = _load(0);
  }

  Future<_Report> _load(int tab) async {
    final store = ref.read(storeProvider);
    final now = DateTime.now();
    final from = switch (tab) {
      1 => now.subtract(const Duration(days: 6)),
      2 => now.subtract(const Duration(days: 29)),
      _ => now,
    };
    final tickets = await store.ticketsBetween(todayKey(from), todayKey(now));
    final expenses = await store.expensesBetween(todayKey(from), todayKey(now));
    return _Report(
      totals: DayTotals.of(todayKey(now), tickets),
      expenses: expenses.fold(
          Money.zero, (Money sum, Expense expense) => sum + expense.amount),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return FutureBuilder<_Report>(
      future: _totals,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final totals =
            data?.totals ?? DayTotals.of(todayKey(DateTime.now()), const []);
        final expenses = data?.expenses ?? Money.zero;
        final drawer = totals.net - expenses;
        final rate = totals.net.piasters == 0
            ? '0.0%'
            : '${(totals.profit.piasters * 1000 / totals.net.piasters).round() / 10}%';

        return SubPage(
          title: '${arabicDate(DateTime.now())} · تقارير',
          subtitle: 'التقارير والأرباح',
          actionIcon: Icons.calendar_today_outlined,
          tabs: const ['اليوم', 'الأسبوع', 'الشهر'],
          tab: _tab,
          onTab: (value) {
            setState(() {
              _tab = value;
              _totals = _load(value);
            });
          },
          body: ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                width: double.infinity,
                color: palette.tonal,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('ربح الفترة',
                        style:
                            TextStyle(fontSize: 12, color: palette.muted)),
                    const SizedBox(height: 2),
                    Text(totals.profit.grouped,
                        style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: palette.ink,
                            letterSpacing: -0.8)),
                    const SizedBox(height: 4),
                    Text(
                      'المبيعات ${totals.net.grouped} − التكلفة ${totals.cost.grouped}',
                      style: TextStyle(fontSize: 11, color: palette.muted),
                    ),
                  ],
                ),
              ),
              ListRow(
                title: 'المبيعات',
                subtitle:
                    '${totals.ticketCount} ${invoicesWord(totals.ticketCount)} · متوسط ${totals.average.grouped}',
                value: totals.net.grouped,
              ),
              ListRow(
                title: 'تكلفة البضاعة',
                subtitle: 'سعر الصيدلي للأصناف المبيعة',
                value: totals.cost.grouped,
              ),
              ListRow(
                title: 'مرتجعات',
                subtitle: 'خصمت قبل الصافي',
                value: totals.returns.grouped,
              ),
              ListRow(
                title: 'مصاريف',
                subtitle: 'نقدي من الدرج',
                value: expenses.grouped,
              ),
              ListRow(
                title: 'صافي الدرج',
                subtitle: '${totals.net.grouped} − ${expenses.grouped}',
                value: drawer.grouped,
              ),
              ListRow(
                title: 'نسبة الربح',
                subtitle: 'من المبيعات',
                value: rate,
              ),
            ],
          ),
          footer: PageAction(
            label: 'مشاركة التقرير',
            icon: Icons.insights,
            onPressed: () async {
              final text = [
                'تقرير ${arabicDate(DateTime.now())}',
                'المبيعات: ${totals.net.grouped}',
                'التكلفة: ${totals.cost.grouped}',
                'المرتجعات: ${totals.returns.grouped}',
                'المصاريف: ${expenses.grouped}',
                'الربح: ${totals.profit.grouped}',
                'الفواتير: ${totals.ticketCount}',
              ].join('\n');
              await Clipboard.setData(ClipboardData(text: text));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('اتنسخ التقرير')),
              );
            },
          ),
        );
      },
    );
  }
}
