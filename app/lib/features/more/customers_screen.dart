import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/arabic_counts.dart';
import '../../data/providers.dart';
import '../../data/shop_stats.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart' show todayKey;
import '../../widgets/sub_page.dart';
import '../../widgets/states.dart';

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

  void _reload() {
    setState(() {
      _stats = ShopStats.load(ref.read(storeProvider));
    });
  }

  /// Opens the one form behind both «عميل جديد» and a tap on a row. The same
  /// fields either way: a name is what a customer is, the phone is how the
  /// counter recognises them next time, and the note is the one free line.
  /// A tap on a row opens what he bought, not the form: the row advertises
  /// إجمالي الشراء and آخر زيارة, so it has to lead to them.
  Future<void> _openHistory(CustomerRowView row) async {
    final store = ref.read(storeProvider);
    final saved =
        row.id == null ? null : await store.customerById(row.id!);
    if (!mounted) return;
    if (saved == null) {
      await _openForm(row);
      if (!mounted) return;
      _reload();
      return;
    }
    await context.push('/customer', extra: saved);
    if (!mounted) return;
    _reload();
  }

  Future<void> _openForm(CustomerRowView? row) async {
    final store = ref.read(storeProvider);
    final saved = row?.id == null ? null : await store.customerById(row!.id!);
    final existing = saved ??
        (row == null
            ? null
            : Customer(
                id: row.id ?? 0,
                name: row.name,
                phone: row.phone,
                note: row.note,
              ));
    var id = existing?.id ?? 0;
    if (id <= 0) {
      final all = await store.customers();
      id = all.fold<int>(0, (max, c) => c.id > max ? c.id : max) + 1;
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => _CustomerSheet(
        store: store,
        id: id,
        existing: saved,
        seedName: existing?.name ?? '',
        seedPhone: existing?.phone ?? '',
        seedNote: existing?.note ?? '',
      ),
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return FutureBuilder<ShopStats>(
      future: _stats,
      builder: (context, snapshot) {
        final stats = snapshot.data;
        final all = stats?.customerRows() ?? const <CustomerRowView>[];
        final now = DateTime.now();
        bool sameDay(DateTime? when) =>
            when != null &&
            when.year == now.year &&
            when.month == now.month &&
            when.day == now.day;
        final today = all.where((row) => sameDay(row.last)).length;
        final thisMonth = all
            .where((row) =>
                row.last != null &&
                row.last!.year == now.year &&
                row.last!.month == now.month)
            .length;
        var rows = all;
        if (_tab == 1) rows = all.where((row) => sameDay(row.last)).toList();

        return SubPage(
          title: '${kCustomers.of(all.length)} · '
              '${thisMonth <= 1 ? 'زار الشهر' : 'زاروا الشهر'} $thisMonth',
          subtitle: 'العملاء',
          actionIcon: Icons.add_rounded,
          onAction: () => _openForm(null),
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
                    ? EmptyState(
                        icon: Icons.people_rounded,
                        title: 'مفيش عملاء مسجلين لسه',
                        reason: _tab == 1 ? 'النهاردة' : null,
                      )
                    : ListView.builder(
                        padding: EdgeInsets.zero,
                        itemCount: rows.length,
                        itemBuilder: (context, index) {
                          final row = rows[index];
                          final last = row.last;
                          final when = last == null
                              ? 'لسه مشتراش'
                              : 'آخر زيارة ${last.day.toString().padLeft(2, '0')}/${last.month.toString().padLeft(2, '0')}';
                          final parts = <String>[
                            if (row.phone.isNotEmpty) row.phone,
                            when,
                            if ((row.note ?? '').trim().isNotEmpty)
                              row.note!.trim(),
                          ];
                          return ListRow(
                            title: row.name,
                            subtitle: parts.join(' · '),
                            value: row.visits == 0 ? '—' : row.total.grouped,
                            caption: row.visits == 0
                                ? 'مسجل'
                                : 'إجمالي الشراء',
                            onTap: () => _openHistory(row),
                          );
                        },
                      ),
              ),
            ],
          ),
          footer: PageAction(
            label: 'عميل جديد',
            icon: Icons.add_rounded,
            onPressed: () => _openForm(null),
          ),
        );
      },
    );
  }
}

/// الاسم والموبايل والملاحظة. Saves the person, not a balance: nothing here
/// can be owed, so nothing here adds up money.
class _CustomerSheet extends StatefulWidget {
  const _CustomerSheet({
    required this.store,
    required this.id,
    required this.existing,
    required this.seedName,
    required this.seedPhone,
    required this.seedNote,
  });

  final PharmacyStore store;
  final int id;
  final Customer? existing;
  final String seedName;
  final String seedPhone;
  final String seedNote;

  @override
  State<_CustomerSheet> createState() => _CustomerSheetState();
}

class _CustomerSheetState extends State<_CustomerSheet> {
  late final TextEditingController _name =
      TextEditingController(text: widget.seedName);
  late final TextEditingController _phone =
      TextEditingController(text: widget.seedPhone);
  late final TextEditingController _note =
      TextEditingController(text: widget.seedNote);
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty || _saving) return;
    setState(() => _saving = true);
    final existing = widget.existing;
    final note = _note.text.trim();
    await widget.store.upsertCustomer(Customer(
      id: widget.id,
      name: name,
      phone: _phone.text.trim(),
      note: note.isEmpty ? null : note,
      createdAt: existing == null || existing.createdAt.isEmpty
          ? todayKey(DateTime.now())
          : existing.createdAt,
      rev: (existing?.rev ?? 0) + 1,
    ));
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    // The button is pinned to the bottom of the sheet and the fields scroll
    // above it, so حفظ is never left under the fold or under the keyboard on
    // a 392-wide phone.
    return ConstrainedBox(
      constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85),
      child: Padding(
      padding: EdgeInsets.fromLTRB(
          18, 16, 18, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(editing ? 'تعديل العميل' : 'عميل جديد',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: kPalette.ink)),
          const SizedBox(height: 12),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _field('الاسم', _name, autofocus: true),
                  const SizedBox(height: 10),
                  _field('الموبايل', _phone, keyboard: TextInputType.phone),
                  const SizedBox(height: 10),
                  _field('ملاحظة', _note),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Full width on purpose: the app's button theme asks for an
          // infinite minimum width, which a Row with a Spacer cannot give it.
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text('حفظ'),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _field(String label, TextEditingController controller,
      {bool autofocus = false, TextInputType? keyboard}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label,
            textAlign: TextAlign.end,
            style: TextStyle(fontSize: 11.5, color: kPalette.muted)),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          autofocus: autofocus,
          keyboardType: keyboard,
          textAlign: TextAlign.end,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: kPalette.app,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: kPalette.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: kPalette.line),
            ),
          ),
        ),
      ],
    );
  }
}
