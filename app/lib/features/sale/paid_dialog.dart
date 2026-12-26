import 'package:flutter/material.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../theme/tokens.dart';

/// «المدفوع» — the phone's own keyboard, one field, and nothing else.
///
/// Returns what he typed, or null when he backs out. An empty field comes back
/// as null too: not saying how much was handed over is a normal answer, and the
/// sale is the total.
Future<Money?> showPaidDialog(
  BuildContext context, {
  required Money total,
  Money? current,
}) {
  return showDialog<Money?>(
    context: context,
    builder: (_) => _PaidDialog(total: total, current: current),
  );
}

class _PaidDialog extends StatefulWidget {
  const _PaidDialog({required this.total, this.current});

  final Money total;
  final Money? current;

  @override
  State<_PaidDialog> createState() => _PaidDialogState();
}

class _PaidDialogState extends State<_PaidDialog> {
  late final TextEditingController _field = TextEditingController(
      text: widget.current == null ? '' : widget.current!.plain);
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _save() {
    final typed = _field.text.trim();
    if (typed.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    final value = Money.tryParse(typed);
    if (value == null || value <= Money.zero) {
      setState(() => _error = 'اكتب رقم صحيح');
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final typed = Money.tryParse(_field.text.trim());
    final change = typed == null ? null : typed - widget.total;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        backgroundColor: palette.surface,
        title: Text('المدفوع',
            style: TextStyle(fontSize: 16, color: palette.ink)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('المطلوب ${widget.total.grouped}',
                style: TextStyle(fontSize: 12.5, color: palette.muted)),
            const SizedBox(height: 8),
            TextField(
              controller: _field,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textDirection: TextDirection.ltr,
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _save(),
              decoration: const InputDecoration(
                labelText: 'اللي العميل ناوله',
                hintText: '0.00',
              ),
            ),
            if (change != null && change > Money.zero) ...[
              const SizedBox(height: 8),
              Text('الباقي ${change.grouped}',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: palette.accent)),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!,
                  style: TextStyle(fontSize: 12, color: palette.danger)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('خلاص',
                style: TextStyle(fontSize: 13.5, color: palette.muted)),
          ),
          TextButton(
            onPressed: _save,
            child: Text('تمام',
                style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: palette.accent)),
          ),
        ],
      ),
    );
  }
}
