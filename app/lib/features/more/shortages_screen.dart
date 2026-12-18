import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/arabic_counts.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/sub_page.dart';

/// نواقص الأدوية — his paper notebook, on the phone. Every day is its own
/// page: he writes an item down by hand, and the till writes one down for him
/// when a box runs out during the day. Yesterday's page stays as he left it.
class ShortagesScreen extends ConsumerStatefulWidget {
  const ShortagesScreen({super.key});

  @override
  ConsumerState<ShortagesScreen> createState() => _ShortagesScreenState();
}

class _ShortagesScreenState extends ConsumerState<ShortagesScreen> {
  final TextEditingController _name = TextEditingController();
  late Future<List<ShortageNote>> _notes;
  late Future<List<Item>> _items;
  DateTime _day = _today();
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _notes = _loadNotes();
    _items = ref.read(storeProvider).allItems();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  String get _dayKey => todayKey(_day);

  /// The date under the day's name, written the way he writes it: 18/12.
  String get _dayShort =>
      '${_day.day.toString().padLeft(2, '0')}/${_day.month.toString().padLeft(2, '0')}';

  Future<List<ShortageNote>> _loadNotes() =>
      ref.read(storeProvider).shortageNotesBetween(_dayKey, _dayKey);

  void _refresh() {
    setState(() {
      _notes = _loadNotes();
      _items = ref.read(storeProvider).allItems();
    });
  }

  void _step(int days) {
    final next = _day.add(Duration(days: days));
    if (next.isAfter(_today())) return;
    setState(() {
      _day = next;
      _notes = _loadNotes();
    });
  }

  Future<void> _add(String name) async {
    final text = name.trim();
    if (text.isEmpty) return;
    final now = DateTime.now();
    await ref.read(storeProvider).insertShortageNoteIfAbsent(ShortageNote(
          id: UlidGenerator().next(),
          date: _dayKey,
          time: formatTime(now),
          name: text,
        ));
    _name.clear();
    _refresh();
  }

  String get _dayLabel {
    final diff = _today().difference(_day).inDays;
    if (diff == 0) return 'النهاردة';
    if (diff == 1) return 'امبارح';
    final day = _day.day.toString().padLeft(2, '0');
    final month = _day.month.toString().padLeft(2, '0');
    return '$day/$month/${_day.year}';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ShortageNote>>(
      future: _notes,
      builder: (context, noteSnapshot) {
        final notes = noteSnapshot.data ?? const <ShortageNote>[];
        return FutureBuilder<List<Item>>(
          future: _items,
          builder: (context, itemSnapshot) {
            final all = itemSnapshot.data ?? const <Item>[];
            final short = all.where((item) => item.isBelowMin).toList()
              ..sort((a, b) => _deficit(a).compareTo(_deficit(b)));
            return SubPage(
              title: _tab == 0
                  ? '${kItems.of(notes.length)} في صفحة $_dayLabel'
                  : '${kItems.of(short.length)} تحت حد الطلب',
              subtitle: 'دفتر النواقص',
              actionIcon: Icons.local_shipping_outlined,
              onAction: () => context.go('/purchase'),
              tabs: [
                'الدفتر ${notes.length}',
                'تحت الحد ${short.length}',
              ],
              tab: _tab,
              onTab: (value) => setState(() => _tab = value),
              body: _tab == 0 ? _notebook(notes) : _underLimit(short),
              footer: _tab == 0 ? _writeRow() : null,
            );
          },
        );
      },
    );
  }

  Widget _notebook(List<ShortageNote> notes) {
    final palette = kPalette;
    final today = DateTime.now();
    final isToday = _dayKey == todayKey(today);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
          child: Row(
            children: [
              IconButton(
                onPressed: () => _step(-1),
                icon: Icon(Icons.chevron_right, color: palette.ink),
                tooltip: 'اليوم اللي قبله',
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(_dayLabel,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: palette.ink)),
                    Text(_dayShort,
                        textDirection: TextDirection.ltr,
                        style:
                            TextStyle(fontSize: 11, color: palette.muted)),
                  ],
                ),
              ),
              IconButton(
                onPressed: isToday ? null : () => _step(1),
                icon: Icon(Icons.chevron_left,
                    color: isToday ? palette.line : palette.ink),
                tooltip: 'اليوم اللي بعده',
              ),
            ],
          ),
        ),
        Container(height: 1, color: palette.line),
        Expanded(
          child: notes.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      'الصفحة فاضية · اكتب الصنف اللي خلص تحت',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: palette.muted),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: notes.length,
                  separatorBuilder: (_, __) =>
                      Divider(height: 1, color: palette.line),
                  itemBuilder: (context, index) {
                    final note = notes[index];
                    return ListRow(
                      title: note.name,
                      subtitle: note.fromSale
                          ? '${note.time} · نزل من البيع'
                          : '${note.time} · كتبته بيدك',
                      value: '',
                      tag: MiniTag(note.fromSale ? 'من البيع' : 'يدوي'),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _underLimit(List<Item> short) {
    final palette = kPalette;
    if (short.isEmpty) {
      return Center(
        child: Text('مفيش أصناف تحت الحد',
            style: TextStyle(fontSize: 14, color: palette.muted)),
      );
    }
    return ListView.separated(
      padding: EdgeInsets.zero,
      itemCount: short.length,
      separatorBuilder: (_, __) => Divider(height: 1, color: palette.line),
      itemBuilder: (context, index) {
        final item = short[index];
        final gone = item.stripsOnHand <= 0;
        return ListRow(
          title: item.name,
          subtitle: '${kBoxes.of(item.stockPacks)} · الحد ${item.minStockAlert}',
          value: '${_deficit(item)}',
          tag: MiniTag(gone ? 'خلص' : 'ناقص'),
          onTap: () => context.go('/inventory'),
        );
      },
    );
  }

  /// The line he writes on: a name and one button, pinned to the bottom edge
  /// of the page so the notebook never ends in empty space.
  Widget _writeRow() {
    final palette = kPalette;
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.line)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _name,
              textInputAction: TextInputAction.done,
              onSubmitted: _add,
              style: TextStyle(fontSize: 14, color: palette.ink),
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'اكتب اسم الصنف الناقص',
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // A fixed width as well as a height: the app's filled-button theme
          // asks for an infinite minimum width, which only a tight box tames.
          SizedBox(
            width: 104,
            height: 48,
            child: FilledButton.icon(
              onPressed: () => _add(_name.text),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('إضافة'),
            ),
          ),
        ],
      ),
    );
  }

  int _deficit(Item item) => item.stripsOnHand - item.minStockAlert * item.parts;
}
