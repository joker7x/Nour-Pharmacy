import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';

/// جرد المخزون — the shelf in his hand.
///
/// He finds an item by name or by the barcode on the box, types what is
/// actually there, and the page says the difference before anything is saved.
/// One save writes the corrections; an item counted equal writes nothing.
class StockCountScreen extends ConsumerStatefulWidget {
  const StockCountScreen({super.key});

  @override
  ConsumerState<StockCountScreen> createState() => _StockCountScreenState();
}

class _Counted {
  _Counted(this.item, this.counted);

  final Item item;
  final int counted;
  int get expected => item.stockPacks;
  int get difference => counted - expected;
}

class _StockCountScreenState extends ConsumerState<StockCountScreen> {
  final TextEditingController _query = TextEditingController();
  final Map<int, _Counted> _counted = {};
  final Map<int, TextEditingController> _fields = {};
  List<Item> _found = const [];
  bool _searching = false;
  bool _saving = false;
  String? _outcome;

  @override
  void dispose() {
    _query.dispose();
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  TextEditingController _field(_Counted row) => _fields.putIfAbsent(
      row.item.id, () => TextEditingController(text: '${row.counted}'));

  Future<void> _search(String value) async {
    final text = value.trim();
    if (text.isEmpty) {
      setState(() => _found = const []);
      return;
    }
    setState(() => _searching = true);
    final store = ref.read(storeProvider);
    final byCode = await store.itemByCode(text);
    final results = await store.searchItems(text, limit: 20);
    if (!mounted) return;
    setState(() {
      _searching = false;
      _found = [
        if (byCode != null) byCode,
        ...results.where((item) => item.id != byCode?.id),
      ];
    });
  }

  Future<void> _add(Item item) async {
    // The baseline is the balance at the moment he puts the item into the
    // count, read fresh from the store: the row he tapped may have come from a
    // search a minute ago, and a box that sold since then is not a shortage he
    // has to find.
    final fresh = await ref.read(storeProvider).itemById(item.id) ?? item;
    if (!mounted) return;
    setState(() {
      _counted[fresh.id] = _Counted(fresh, fresh.stockPacks);
      _fields.remove(item.id)?.dispose();
      _found = const [];
      _query.clear();
    });
  }

  /// Saves the count, and never blind.
  ///
  /// A count takes minutes and is saved at the end, so a sale or a delivery
  /// can move an item in between. Every row is re-read here before anything is
  /// written:
  ///
  /// * what he counted is a finding about the shelf at the moment he counted,
  ///   so the correction is still «counted minus what the app said then».
  ///   Applying that as a delta on the balance as it stands now keeps whatever
  ///   moved in between: 24 expected, he counts 15, one box sells, 23 - 9 = 14,
  ///   which is 15 on the shelf minus the box that left.
  /// * a row whose balance moved is named in the answer, so he is never told
  ///   «saved» over a shelf that changed under him.
  /// * a row that would go negative, more sold than the shelf ever had, is
  ///   refused and named instead of written.
  ///
  /// The deltas and their movements land in one transaction, so a failure
  /// halfway cannot leave a balance corrected with no entry to explain it.
  Future<void> _save() async {
    final changed = _counted.values.where((row) => row.difference != 0).toList();
    if (changed.isEmpty) {
      setState(() => _outcome = 'مفيش فرق في حاجة — مفيش حاجة اتحفظت.');
      return;
    }
    setState(() {
      _saving = true;
      _outcome = null;
    });
    final store = ref.read(storeProvider);
    final stamp = DateTime.now();
    final id = 'count:${stamp.millisecondsSinceEpoch}';
    final applied = <(int, int)>[];
    final moved = <String>[];
    final refused = <String>[];
    for (final row in changed) {
      final now = await store.itemById(row.item.id);
      if (now == null) {
        refused.add('${row.item.name}: الصنف مش موجود في المخزون');
        continue;
      }
      final delta = row.difference;
      // The row's baseline is the balance when he counted it. If the balance
      // has moved since, there is no honest way to tell whether the movement
      // came before his count or after it: subtracting his number from the old
      // balance would take a sold box off the shelf twice, and adding it to
      // the new one would put it back. So the row is refused, and he counts
      // that one again against the balance it has now.
      if (now.stockPacks != row.expected) {
        moved.add('${row.item.name}: كان ${row.expected}، بقى ${now.stockPacks} — '
            'عُدّه تاني');
        continue;
      }
      if (now.stockPacks + delta < 0) {
        refused.add('${row.item.name}: الرصيد ${now.stockPacks} علبة، '
            'والتصحيح $delta كان هيخليه بالسالب');
        continue;
      }
      applied.add((now.id, delta));
    }
    if (applied.isEmpty) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        final parts = <String>['مفيش حاجة اتحفظت.'];
        if (moved.isNotEmpty) {
          parts.add('الرصيد اتغيّر بعد العدّ: ${moved.join(' · ')}');
        }
        if (refused.isNotEmpty) parts.add(refused.join(' · '));
        _outcome = parts.join(' ');
      });
      return;
    }
    await store.inTransaction(() async {
      await store.applyStockDeltas([
        for (final row in applied)
          StockDelta(itemId: row.$1, packsDelta: row.$2, unitsDelta: 0),
      ]);
      await store.recordStockMovements([
        for (final row in applied)
          StockMovement(
            id: '$id:${row.$1}',
            itemId: row.$1,
            refType: 'adjust',
            refId: id,
            packsDelta: row.$2,
            unitsDelta: 0,
            at: stamp.toIso8601String(),
            reason: 'جرد',
          ),
      ]);
    });
    if (!mounted) return;
    setState(() {
      _saving = false;
      _counted.clear();
      for (final field in _fields.values) {
        field.dispose();
      }
      _fields.clear();
      final parts = <String>['اتحفظ ${applied.length} تصحيح على المخزون.'];
      if (moved.isNotEmpty) {
        parts.add('الرصيد اتغيّر بعد العدّ، فما اتحفظش لهم حاجة: '
            '${moved.join(' · ')}');
      }
      if (refused.isNotEmpty) parts.add('ما اتحفظش: ${refused.join(' · ')}');
      _outcome = parts.join(' ');
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return SubPage(
      title: 'جرد المخزون',
      subtitle: _counted.isEmpty
          ? 'دوّر بالاسم أو امسح الباركود'
          : '${_counted.length} صنف في الجرد',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _query,
              textAlign: TextAlign.end,
              textInputAction: TextInputAction.search,
              onChanged: _search,
              onSubmitted: _search,
              style: TextStyle(fontSize: 14, color: palette.ink),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'اسم الصنف أو الباركود',
                hintStyle: TextStyle(fontSize: 13, color: palette.muted),
                prefixIcon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                suffixIcon: _searching
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: Center(
                            child: CircularProgressIndicator(strokeWidth: 2)))
                    : null,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Radii.field),
                  borderSide: BorderSide(color: palette.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Radii.field),
                  borderSide: BorderSide(color: palette.line),
                ),
              ),
            ),
          ),
          if (_outcome != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: palette.tint,
                  borderRadius: BorderRadius.circular(Radii.field),
                ),
                child: Text(_outcome!,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: palette.ink)),
              ),
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                for (final item in _found)
                  InkWell(
                    onTap: () => _add(item),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(Radii.card),
                        border: Border.all(color: palette.line),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.add_rounded, size: 18, color: palette.accent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                    fontSize: 13.5, color: palette.ink)),
                          ),
                          const SizedBox(width: 8),
                          Text('${item.stockPacks} علبة',
                              style: TextStyle(
                                  fontSize: 12, color: palette.muted)),
                        ],
                      ),
                    ),
                  ),
                for (final row in _counted.values) _row(palette, row),
              ],
            ),
          ),
        ],
      ),
      footer: _counted.isEmpty
          ? null
          : Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'بيحفظ…' : 'حفظ الجرد',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
    );
  }

  Widget _row(Palette palette, _Counted row) {
    final difference = row.difference;
    // A short count is the one that costs money: it gets the reading colour,
    // not the pale fill the banners use.
    final colour = difference == 0
        ? palette.muted
        : difference > 0
            ? palette.accent
            : palette.danger;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => setState(() {
                  _counted.remove(row.item.id);
                  _fields.remove(row.item.id)?.dispose();
                }),
                icon: Icon(Icons.close_rounded, size: 18, color: palette.muted),
                visualDensity: VisualDensity.compact,
              ),
              Expanded(
                child: Text(row.item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: palette.ink)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              SizedBox(
                width: 92,
                child: TextField(
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textAlign: TextAlign.center,
                  controller: _field(row),
                  onChanged: (value) => setState(() => _counted[row.item.id] =
                      _Counted(row.item, int.tryParse(value) ?? 0)),
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: palette.ink),
                  decoration: InputDecoration(
                    isDense: true,
                    suffixText: 'علبة',
                    suffixStyle:
                        TextStyle(fontSize: 11, color: palette.muted),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(Radii.field),
                      borderSide: BorderSide(color: palette.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(Radii.field),
                      borderSide: BorderSide(color: palette.line),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'المفروض ${row.expected} علبة',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 12, color: palette.muted),
                ),
              ),
              SizedBox(
                width: 44,
                child: Text(
                  difference == 0
                      ? '0'
                      : difference > 0
                          ? '+$difference'
                          : '$difference',
                  textAlign: TextAlign.left,
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: colour),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
