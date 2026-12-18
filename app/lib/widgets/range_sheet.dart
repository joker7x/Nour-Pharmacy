import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Picks the two ends of a period in one small sheet: من and إلى, each one a
/// single date picker. Flutter's own range picker overflows a 392 wide phone
/// in Arabic, and a sideways-scrolling bar is worse than a sheet, so the
/// shop's own two dates are asked for here.
Future<DateTimeRange?> pickShopRange(
  BuildContext context, {
  DateTime? from,
  DateTime? to,
}) {
  return showDialog<DateTimeRange>(
    context: context,
    builder: (dialogContext) => _RangeSheet(from: from, to: to),
  );
}

class _RangeSheet extends StatefulWidget {
  const _RangeSheet({this.from, this.to});

  final DateTime? from;
  final DateTime? to;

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
              ? () => Navigator.of(context).pop(
                    DateTimeRange(start: _from!, end: _to!),
                  )
              : null,
          child: Text('تم',
              style: TextStyle(
                  fontSize: 14,
                  color: ready ? palette.accent : palette.muted)),
        ),
      ],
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
            Icon(Icons.event, size: 16, color: palette.muted),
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
