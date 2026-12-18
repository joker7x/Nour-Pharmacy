import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart' show todayKey;
import '../../widgets/sub_page.dart';

/// الورديات والخزينة — page 16. What the drawer should hold, what was counted,
/// and the difference between them. Closing the shift is the one write that
/// waits until the app is in his hand.
class ShiftScreen extends ConsumerStatefulWidget {
  const ShiftScreen({super.key});

  @override
  ConsumerState<ShiftScreen> createState() => _ShiftScreenState();
}

class _ShiftScreenState extends ConsumerState<ShiftScreen> {
  late Future<DayTotals> _totals;
  final TextEditingController _counted = TextEditingController();

  @override
  void initState() {
    super.initState();
    _totals = _load();
  }

  Future<DayTotals> _load() async {
    final store = ref.read(storeProvider);
    final today = todayKey(DateTime.now());
    final tickets = await store.ticketsForDate(today);
    return DayTotals.of(today, tickets);
  }

  @override
  void dispose() {
    _counted.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return FutureBuilder<DayTotals>(
      future: _totals,
      builder: (context, snapshot) {
        final totals = snapshot.data ??
            DayTotals.of(todayKey(DateTime.now()), const []);
        final expected = totals.net;
        final counted = Money.tryParse(_counted.text.trim());
        final difference = counted == null ? Money.zero : counted - expected;
        final shift = totals.ticketCount == 0 ? 1 : 1;

        return SubPage(
          title: 'وردية #$shift · تقفيل اليوم',
          subtitle: 'الورديات والخزينة',
          actionIcon: Icons.payments_outlined,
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
                    Text('الدرج المتوقع',
                        style:
                            TextStyle(fontSize: 12, color: palette.muted)),
                    const SizedBox(height: 2),
                    Text(expected.grouped,
                        style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: palette.ink,
                            letterSpacing: -0.8)),
                    const SizedBox(height: 4),
                    Text(
                      'مبيعات نقدية ${totals.gross.grouped} − مرتجعات ${totals.returns.grouped}',
                      style: TextStyle(fontSize: 11, color: palette.muted),
                    ),
                  ],
                ),
              ),
              ListRow(
                title: 'مبيعات نقدية',
                subtitle: '${totals.ticketCount} فاتورة · كلها كاش',
                value: totals.gross.grouped,
              ),
              ListRow(
                title: 'مرتجعات',
                subtitle: 'خصمت قبل الصافي',
                value: totals.returns.grouped,
              ),
              ListRow(
                title: 'مصاريف',
                subtitle: 'نقدي من الدرج',
                value: '0.00',
              ),
              ListRow(
                title: 'مشتريات كاش',
                subtitle: 'بتتحسب من فاتورة المورد',
                value: '0.00',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('المعدود في الدرج',
                              style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: palette.ink)),
                          Text('عدّ النقد واكتب الرقم',
                              style: TextStyle(
                                  fontSize: 11.5, color: palette.muted)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 130,
                      child: TextField(
                        controller: _counted,
                        textAlign: TextAlign.end,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: palette.accent),
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText: '0.00',
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 10, vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ListRow(
                title: 'الفرق',
                subtitle: 'المعدود − المتوقع',
                value: difference.grouped,
              ),
            ],
          ),
          footer: PageAction(
            label: 'تقفيل الوردية · ${expected.grouped}',
            icon: Icons.check,
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('التقفيل هيتفعّل مع أول نسخة على جهازك')),
            ),
          ),
        );
      },
    );
  }
}
