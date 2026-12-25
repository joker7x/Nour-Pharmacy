import 'package:flutter/material.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../theme/tokens.dart';

/// A discount he says out loud: «خصم ٢ جنيه».
///
/// The cart's other discount is five preset percentages on a line. A counter
/// discount is usually a round number of pounds off the whole invoice, so this
/// one takes an amount, shows what is left to pay, and says plainly when it
/// takes the invoice under cost. On by default since he asked for it on; the
/// flag still lets a build leave it out with `--dart-define=freeDiscount=false`.
const bool kFreeDiscount = bool.fromEnvironment('freeDiscount', defaultValue: true);

/// The sheet as it would open from the cart: the amount, four round amounts he
/// can tap instead of typing, and what is left to pay after it.
class FreeDiscountSheet extends StatefulWidget {
  const FreeDiscountSheet({super.key, required this.total, this.cost});

  /// What the invoice comes to before the discount.
  final Money total;

  /// What the goods cost the shop, when it is known, so the sheet can say
  /// plainly when a discount takes the invoice under cost.
  final Money? cost;

  @override
  State<FreeDiscountSheet> createState() => _FreeDiscountSheetState();
}

class _FreeDiscountSheetState extends State<FreeDiscountSheet> {
  final TextEditingController _amount = TextEditingController();

  Money get _discount => Money.tryParse(_amount.text.trim()) ?? Money.zero;

  Money get _after {
    final left = widget.total - _discount;
    return left.piasters < 0 ? Money.zero : left;
  }

  bool get _tooMuch => _discount > widget.total;

  bool get _underCost {
    final cost = widget.cost;
    return cost != null && _after < cost;
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('خصم على الفاتورة',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: palette.ink)),
              const Spacer(),
              Text(widget.total.grouped,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: palette.muted)),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            textAlign: TextAlign.end,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: palette.ink),
            decoration: InputDecoration(
              isDense: true,
              hintText: '0.00',
              suffixText: 'جنيه',
              suffixStyle: TextStyle(fontSize: 12, color: palette.muted),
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
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final note in const ['1', '2', '5', '10'])
                InkWell(
                  onTap: () => setState(() => _amount.text = note),
                  borderRadius: BorderRadius.circular(Radii.pill),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: palette.tint,
                      borderRadius: BorderRadius.circular(Radii.pill),
                    ),
                    child: Text('$note جنيه',
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: palette.accent)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: palette.tint,
              borderRadius: BorderRadius.circular(Radii.field),
            ),
            child: Row(
              children: [
                Text('المطلوب بعد الخصم',
                    style: TextStyle(fontSize: 12.5, color: palette.ink)),
                const Spacer(),
                Text(_after.grouped,
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: palette.ink)),
              ],
            ),
          ),
          if (_tooMuch || _underCost) ...[
            const SizedBox(height: 8),
            Text(
              _tooMuch
                  ? 'الخصم أكبر من الفاتورة — قلّل المبلغ'
                  : 'الفاتورة بقت تحت التكلفة',
              textAlign: TextAlign.end,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _tooMuch ? palette.danger : palette.warm),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('رجوع',
                        style: TextStyle(fontSize: 14, color: palette.ink)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: _tooMuch || _discount.piasters == 0
                        ? null
                        : () => Navigator.of(context).pop(_discount),
                    child: Text('خصم ${_discount.grouped}',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
