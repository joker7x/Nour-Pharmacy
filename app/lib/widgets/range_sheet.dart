import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// A period: either one of the named presets, or two dates he picked.
class ShopRange {
  const ShopRange.preset(this.preset)
      : from = null,
        to = null;

  const ShopRange.dates(this.from, this.to) : preset = null;

  /// 0 الكل، 1 الشهر ده، 2 آخر 3 شهور.
  final int? preset;
  final DateTime? from;
  final DateTime? to;
}

/// Picks the period in one small sheet: the presets he uses, or من and إلى,
/// each one a single date picker. Flutter's own range picker overflows a 392
/// wide phone in Arabic, and a chip row that wraps or scrolls sideways reads
/// as a broken bar, so one chip carries the whole period and this sheet asks
/// for it.
Future<ShopRange?> pickShopRange(
  BuildContext context, {
  DateTime? from,
  DateTime? to,
  List<String>? presets,
  int? preset,
}) {
  return showDialog<ShopRange>(
    context: context,
    builder: (dialogContext) => _RangeSheet(
      from: from,
      to: to,
      presets: presets,
      preset: preset,
    ),
  );
}

class _RangeSheet extends StatefulWidget {
  const _RangeSheet({this.from, this.to, this.presets, this.preset});

  final DateTime? from;
  final DateTime? to;
  final List<String>? presets;
  final int? preset;

  @override
  State<_RangeSheet> createState() => _RangeSheetState();
}

class _RangeSheetState extends State<_RangeSheet> {
  DateTime? _from;
  DateTime? _to;

  @override
  void initState() {
    super.initState();
    _from = widget.from;
    _to = widget.to;
  }

  String _label(DateTime? date, String empty) {
    if (date == null) return empty;
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year}';
  }

  Future<void> _pick(bool isFrom) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (isFrom ? _from : _to) ?? now,
      firstDate: DateTime(2020),
      lastDate: now,
      locale: const Locale('ar', 'EG'),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isFrom) {
        _from = picked;
        if (_to != null && _to!.isBefore(picked)) _to = picked;
      } else {
        _to = picked;
        if (_from != null && _from!.isAfter(picked)) _from = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final ready = _from != null && _to != null;
    return AlertDialog(
      backgroundColor: palette.surface,
      title: Text('المدة',
          style: TextStyle(
              fontSize: 16, fontWeight: FontWeight.w700, color: palette.ink)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.presets != null) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                for (var i = 0; i < widget.presets!.length; i++)
                  _presetChip(widget.presets![i], i),
              ],
            ),
            const SizedBox(height: 10),
          ],
          _row('من', _label(_from, 'اختار البداية'), () => _pick(true)),
          const SizedBox(height: 6),
          _row('إلى', _label(_to, 'اختار النهاية'), () => _pick(false)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('رجوع',
              style: TextStyle(fontSize: 14, color: palette.ink)),
        ),
        TextButton(
          onPressed: ready
              ? () => Navigator.of(context)
                  .pop(ShopRange.dates(_from!, _to!))
              : null,
          child: Text('تم',
              style: TextStyle(
                  fontSize: 14,
                  color: ready ? palette.accent : palette.muted)),
        ),
      ],
    );
  }

  Widget _presetChip(String label, int value) {
    final palette = kPalette;
    final on = widget.preset == value && _from == null && _to == null;
    return InkWell(
      onTap: () => Navigator.of(context).pop(ShopRange.preset(value)),
      borderRadius: BorderRadius.circular(Radii.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: on ? palette.tint : palette.surface,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(color: on ? palette.accent : palette.line),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: on ? palette.accent : palette.muted)),
      ),
    );
  }

  Widget _row(String label, String value, VoidCallback onTap) {
    final palette = kPalette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(color: palette.line),
        ),
        child: Row(
          children: [
            Icon(Icons.event_rounded, size: 16, color: palette.muted),
            const SizedBox(width: 6),
            Text(value,
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 13, color: palette.ink)),
            const Spacer(),
            Text(label,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: palette.ink)),
          ],
        ),
      ),
    );
  }
}
