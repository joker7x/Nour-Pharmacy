import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/shop_stats.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart' show invoicesWord, todayKey;
import '../../widgets/notice.dart';
import '../../widgets/states.dart';
import '../../widgets/sub_page.dart';
import '../../widgets/range_sheet.dart';

/// التقارير والأرباح — page 15. Sales, cost, returns and the profit left
/// between them, over the period he picks: a day, a week, two weeks or a
/// month. The same figures, counted over the days of that period.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _Report {
  const _Report({
    required this.totals,
    required this.expenses,
    required this.opening,
  });

  final DayTotals totals;
  final Money expenses;

  /// The cash the period opened on: the opening of the first shift in it, or,
  /// while that shift is still open, the counted cash of the last shift
  /// before it. Same chain the shift screen keeps.
  final Money opening;

  Money get drawer => opening + totals.net - expenses;
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  late Future<_Report> _totals;
  int _tab = 0;
  final NoticeController _notice = NoticeController();

  @override
  void dispose() {
    _notice.dispose();
    super.dispose();
  }

  /// A period he picks himself, on top of the four tabs. Set means the tabs
  /// step aside and the report counts his own two dates.
  DateTime? _from;
  DateTime? _to;

  /// اليوم، الأسبوع، أسبوعين، الشهر: each one reaches back its own number of
  /// days, today included.
  static const List<String> _periods = [
    'اليوم',
    'الأسبوع',
    'أسبوعين',
    'الشهر',
  ];

  static const List<int> _days = [1, 7, 14, 30];

  @override
  void initState() {
    super.initState();
    _totals = _load(0);
  }

  DateTime get _start {
    final custom = _from;
    if (custom != null) return custom;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return today.subtract(Duration(days: _days[_tab] - 1));
  }

  DateTime get _end {
    final custom = _to;
    if (custom != null) return custom;
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  bool get _isCustom => _from != null || _to != null;

  String get _title => _isCustom ? 'فترة محددة · تقارير' : '${_periods[_tab]} · تقارير';

  String get _range {
    final from = _start;
    final to = _end;
    String two(int value) => value.toString().padLeft(2, '0');
    if (!_isCustom && _days[_tab] == 1) {
      return '${two(to.day)}/${two(to.month)}/${to.year}';
    }
    return 'من ${two(from.day)}/${two(from.month)} إلى '
        '${two(to.day)}/${two(to.month)}';
  }

  Future<_Report> _load(int tab) async {
    final store = ref.read(storeProvider);
    final from = _start;
    final to = _end;
    final fromKey = todayKey(from);
    final toKey = todayKey(to);
    final tickets =
        liveTickets(await store.ticketsBetween(fromKey, toKey));
    final expenses = await store.expensesBetween(fromKey, toKey);
    final shifts = await store.closedShifts(limit: 120);
    final inPeriod = shifts
        .where((shift) =>
            shift.date.compareTo(fromKey) >= 0 &&
            shift.date.compareTo(toKey) <= 0)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final before = shifts
        .where((shift) => shift.date.compareTo(fromKey) < 0)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final opening = inPeriod.isNotEmpty
        ? inPeriod.first.opening
        : (before.isNotEmpty ? before.first.counted : Money.zero);
    return _Report(
      totals: DayTotals.of(toKey, tickets),
      expenses: DrawerTotals.of(expenses).outCash,
      opening: opening,
    );
  }

  /// من and إلى in one chip: two chips cannot both fit on one line once the
  /// labels carry dates, and a chip row that wraps reads as a broken bar.
  Future<void> _pickRange() async {
    final picked = await pickShopRange(context, from: _from, to: _to);
    if (picked == null || !mounted) return;
    if (picked.from == null || picked.to == null) return;
    setState(() {
      _from = picked.from;
      _to = picked.to;
      _totals = _load(_tab);
    });
  }

  String _rangeLabel() {
    String two(int value) => value.toString().padLeft(2, '0');
    final from = _from;
    final to = _to;
    if (from == null || to == null) return 'المدة';
    return '${two(from.day)}/${two(from.month)} — ${two(to.day)}/${two(to.month)}';
  }

  Widget _rangeChipPick() {
    final palette = kPalette;
    final on = _from != null && _to != null;
    return InkWell(
      onTap: _pickRange,
      borderRadius: BorderRadius.circular(Radii.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: on ? palette.tint : palette.surface,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(color: on ? palette.accent : palette.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.event_rounded,
                size: 14, color: on ? palette.accent : palette.muted),
            const SizedBox(width: 4),
            Text(_rangeLabel(),
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: on ? palette.accent : palette.muted)),
          ],
        ),
      ),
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
        final opening = data?.opening ?? Money.zero;
        final drawer = data?.drawer ?? Money.zero;
        final rate = totals.net.piasters == 0
            ? '0.0%'
            : '${(totals.profit.piasters * 1000 / totals.net.piasters).round() / 10}%';

        // Nothing has arrived yet: the page shows its own shape instead of a
        // report full of zeros, which he could read as a real day.
        if (!snapshot.hasData &&
            snapshot.connectionState == ConnectionState.waiting) {
          return SubPage(
            notice: NoticeLine(controller: _notice),
            title: _title,
            subtitle: '$_range · التقارير والأرباح',
            tabs: _periods,
            tab: _tab,
            onTab: (value) {
              setState(() {
                _tab = value;
                _from = null;
                _to = null;
                _totals = _load(value);
              });
            },
            body: const Padding(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: ListSkeleton(rows: 6, height: 62),
            ),
          );
        }

        return SubPage(
          notice: NoticeLine(controller: _notice),
          title: _title,
          subtitle: '$_range · التقارير والأرباح',
          actionIcon: Icons.calendar_today_rounded,
          tabs: _periods,
          tab: _tab,
          onTab: (value) {
            setState(() {
              _tab = value;
              _from = null;
              _to = null;
              _totals = _load(value);
            });
          },
          body: ListView(
            padding: EdgeInsets.zero,
            children: [
              // Any period he wants, on top of the four tabs.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    _rangeChipPick(),
                    const Spacer(),
                    if (_isCustom)
                      InkWell(
                        onTap: () => setState(() {
                          _from = null;
                          _to = null;
                          _totals = _load(_tab);
                        }),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(Icons.close_rounded,
                              size: 16, color: palette.muted),
                        ),
                      ),
                  ],
                ),
              ),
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
                title: 'رصيد افتتاحي',
                subtitle: opening.isZero
                    ? 'مفيش وردية قبل الفترة'
                    : 'الدرج اللي فتحت بيه الفترة',
                value: opening.grouped,
              ),
              ListRow(
                title: 'صافي الدرج',
                subtitle:
                    '${opening.grouped} + ${totals.net.grouped} − ${expenses.grouped}',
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
            icon: Icons.insights_rounded,
            onPressed: () async {
              final text = [
                'تقرير ${_periods[_tab]} · $_range',
                'المبيعات: ${totals.net.grouped} $kCurrency',
                'التكلفة: ${totals.cost.grouped} $kCurrency',
                'المرتجعات: ${totals.returns.grouped} $kCurrency',
                'المصاريف: ${expenses.grouped} $kCurrency',
                'الربح: ${totals.profit.grouped} $kCurrency',
                'الفواتير: ${totals.ticketCount}',
              ].join('\n');
              await Clipboard.setData(ClipboardData(text: text));
              if (!context.mounted) return;
              _notice.say('اتنسخ التقرير — جاهز للّزق في واتساب');
            },
          ),
        );
      },
    );
  }
}
