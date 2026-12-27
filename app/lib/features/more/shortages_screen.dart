import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/arabic_counts.dart';
import '../../data/shortages.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/states.dart';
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
  Set<int> _moved = const {};
  DateTime _day = _today();
  int _tab = 0;

  /// Lines already swiped off the page, kept out of the list until the page is
  /// read again. A dismissed row has to leave the tree in the same frame it is
  /// dismissed in, or the widget fights the list.
  final Set<String> _gone = {};

  /// The two fields of the edit sheet, owned by the screen so they outlive the
  /// sheet's closing animation.
  final TextEditingController _editName = TextEditingController();
  final TextEditingController _editNote = TextEditingController();

  @override
  void initState() {
    super.initState();
    _notes = _loadNotes();
    _items = ref.read(storeProvider).allItems();
    _loadMoved().then((moved) {
      if (moved.isNotEmpty && mounted) setState(() => _moved = moved);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _editName.dispose();
    _editNote.dispose();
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

  /// The same definition of a shortage the home page, المخزون and المزيد use:
  /// an item an operation has touched that is under its own limit. One rule,
  /// four screens, one number.
  Future<Set<int>> _loadMoved() =>
      ref.read(storeProvider).movedItemIds();

  void _refresh() {
    setState(() {
      _notes = _loadNotes();
      _items = ref.read(storeProvider).allItems();
      _loadMoved().then((moved) {
        if (mounted) setState(() => _moved = moved);
      });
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

  /// The lines he might mean, from the items already in his data: the name, the
  /// code and the barcode all match, so he can pick the real item instead of
  /// typing its name again and leaving a loose string on the page.
  Future<List<Item>> _suggestions() async {
    final text = _name.text.trim();
    if (text.isEmpty) return const [];
    final all = await _items;
    final needle = text.toLowerCase();
    final hits = all.where((item) {
      if (item.hidden) return false;
      return item.name.toLowerCase().contains(needle) ||
          item.itemCode.toLowerCase().contains(needle) ||
          (item.commercialName ?? '').toLowerCase().contains(needle);
    }).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return hits.take(5).toList();
  }

  Future<void> _add(String name, {Item? item}) async {
    final text = (item?.name ?? name).trim();
    if (text.isEmpty) return;
    final now = DateTime.now();
    await ref.read(storeProvider).insertShortageNoteIfAbsent(ShortageNote(
          id: UlidGenerator().next(),
          date: _dayKey,
          time: formatTime(now),
          name: text,
          // The line carries the item's own id when he picked one, so the
          // shortage points at the stock item and not at a name that happens
          // to look like it.
          itemId: item?.id,
        ));
    _name.clear();
    setState(() {});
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
        final notes = (noteSnapshot.data ?? const <ShortageNote>[])
            .where((note) => !_gone.contains(note.id))
            .toList();
        return FutureBuilder<List<Item>>(
          future: _items,
          builder: (context, itemSnapshot) {
            final all = itemSnapshot.data ?? const <Item>[];
            final short = all
                .where((item) => isShortage(item, _moved))
                .toList()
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
                        style: TextStyle(fontSize: 11, color: palette.muted)),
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
                    return Dismissible(
                      key: ValueKey(note.id),
                      direction: DismissDirection.horizontal,
                      background: _swipeBackground(palette),
                      secondaryBackground: _swipeBackground(palette),
                      onDismissed: (_) => _delete(note),
                      child: ListRow(
                        title: note.name,
                        subtitle: [
                          note.time,
                          note.fromSale ? 'نزل من البيع' : 'كتبته بيدك',
                          if ((note.note ?? '').trim().isNotEmpty)
                            note.note!.trim(),
                        ].join(' · '),
                        value: note.quantity > 1 ? '${note.quantity}' : '',
                        caption: note.quantity > 1 ? 'ناقص' : null,
                        tag: MiniTag(note.fromSale ? 'من البيع' : 'يدوي'),
                        onTap: () => _edit(note),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _swipeBackground(Palette palette) => Container(
        color: palette.hot,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Icon(Icons.delete_outline, size: 18, color: palette.onHot),
            const SizedBox(width: 6),
            Text('امسح', style: TextStyle(fontSize: 12, color: palette.onHot)),
          ],
        ),
      );

  /// A line off the page, with the way back in his hand for a few seconds: the
  /// notebook is written in a hurry and a wrong swipe must not cost him a name.
  Future<void> _delete(ShortageNote note) async {
    setState(() => _gone.add(note.id));
    await ref.read(storeProvider).deleteShortageNote(note.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text('اتشال «${note.name}»',
            textDirection: TextDirection.rtl,
            style: const TextStyle(fontSize: 13)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: kPalette.ink,
        duration: const Duration(seconds: 6),
        action: SnackBarAction(
          label: 'رجّعه',
          textColor: kPalette.tint,
          onPressed: () async {
            await ref.read(storeProvider).insertShortageNoteIfAbsent(note);
            if (!mounted) return;
            setState(() => _gone.remove(note.id));
          },
        ),
      ));
  }

  /// The line itself: the name, how many he is short of, and a note beside it.
  Future<void> _edit(ShortageNote note) async {
    final palette = kPalette;
    _editName.text = note.name;
    _editNote.text = note.note ?? '';
    var quantity = note.quantity < 1 ? 1 : note.quantity;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              18, 16, 18, MediaQuery.of(sheetContext).viewInsets.bottom + 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('تعديل السطر',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: palette.ink)),
                const SizedBox(height: 12),
                TextField(
                  controller: _editName,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 14, color: palette.ink),
                  decoration: const InputDecoration(
                    isDense: true,
                    hintText: 'اسم الصنف',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text('ناقص كام؟',
                          textAlign: TextAlign.end,
                          style: TextStyle(fontSize: 13, color: palette.ink)),
                    ),
                    _round(palette, Icons.remove,
                        quantity > 1 ? () => setSheet(() => quantity--) : null),
                    Container(
                      constraints: const BoxConstraints(minWidth: 56),
                      alignment: Alignment.center,
                      child: Text('$quantity',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: palette.ink)),
                    ),
                    _round(
                        palette, Icons.add, () => setSheet(() => quantity++)),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _editNote,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 13.5, color: palette.ink),
                  decoration: const InputDecoration(
                    isDense: true,
                    hintText: 'ملاحظة (اختياري)',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(sheetContext).pop(false),
                      child: Text('مسح السطر',
                          style: TextStyle(color: palette.onHot)),
                    ),
                    const Spacer(),
                    FilledButton(
                      style: FilledButton.styleFrom(
                          minimumSize: const Size(96, Sizes.button)),
                      onPressed: () => Navigator.of(sheetContext).pop(true),
                      child: const Text('حفظ'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final keptName = _editName.text.trim();
    final keptNote = _editNote.text.trim();
    if (!mounted || saved == null) return;
    if (saved == false) {
      await _delete(note);
      return;
    }
    await ref.read(storeProvider).saveShortageNote(note.copyWith(
          name: keptName.isEmpty ? note.name : keptName,
          quantity: quantity,
          note: keptNote.isEmpty ? null : keptNote,
          clearNote: keptNote.isEmpty,
        ));
    _refresh();
  }

  Widget _round(Palette palette, IconData icon, VoidCallback? onTap) {
    final live = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.pill),
      child: Container(
        width: 34,
        height: 34,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: live ? palette.tint : palette.surface,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(color: live ? palette.accent : palette.line),
        ),
        child:
            Icon(icon, size: 18, color: live ? palette.accent : palette.line),
      ),
    );
  }

  Widget _underLimit(List<Item> short) {
    final palette = kPalette;
    if (short.isEmpty) {
      return const EmptyState(
        icon: Icons.check_circle_outline,
        title: 'مفيش أصناف تحت الحد',
        reason: 'كل صنف عنده رصيد فوق حد الطلب بتاعه',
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
          subtitle:
              '${kBoxes.of(item.stockPacks)} · الحد ${item.minStockAlert}',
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FutureBuilder<List<Item>>(
            future: _suggestions(),
            builder: (context, snapshot) {
              final hits = snapshot.data ?? const <Item>[];
              if (hits.isEmpty) return const SizedBox.shrink();
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: palette.tint,
                  borderRadius: BorderRadius.circular(Radii.field),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final item in hits)
                      InkWell(
                        onTap: () => _add(item.name, item: item),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 9),
                          child: Row(
                            children: [
                              Text(
                                item.stripsOnHand > 0
                                    ? '${item.stripsOnHand ~/ item.parts} علبة'
                                    : 'خلص',
                                style: TextStyle(
                                    fontSize: 11, color: palette.muted),
                              ),
                              const Spacer(),
                              Text(item.name,
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: palette.ink)),
                              const SizedBox(width: 6),
                              Text(item.itemCode,
                                  style: TextStyle(
                                      fontSize: 10.5, color: palette.muted)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          Row(
        children: [
          Expanded(
            child: TextField(
              controller: _name,
              textInputAction: TextInputAction.done,
              onSubmitted: (text) => _add(text),
              onChanged: (_) => setState(() {}),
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
        ],
      ),
    );
  }

  int _deficit(Item item) =>
      item.stripsOnHand - item.minStockAlert * item.parts;
}
