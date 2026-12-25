import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/arabic_counts.dart';
import '../../data/providers.dart';
import '../../theme/tokens.dart';
import 'sale_controller.dart';

/// الدفع as a sheet over the invoice, the way he approved it: the sale stays
/// on screen behind it, the amount is the biggest thing in the sheet, and the
/// sale is saved once, here, with the cash that was actually taken.
/// Returns the ticket once the sale is saved, so the screen that opened the
/// sheet does the walking. A sheet that navigates while it is closing leaves
/// its barrier behind, and a barrier eats the next tap.
Future<PosTicket?> showCashSheet(BuildContext context) {
  return showModalBottomSheet<PosTicket>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _CashSheet(),
  );
}

class _CashSheet extends ConsumerStatefulWidget {
  const _CashSheet();

  @override
  ConsumerState<_CashSheet> createState() => _CashSheetState();
}

class _CashSheetState extends ConsumerState<_CashSheet> {
  String _entry = '';

  Money get _received =>
      _entry.isEmpty ? Money.zero : (Money.tryParse(_entry) ?? Money.zero);

  void _tap(String key) {
    setState(() {
      if (key == 'مسح') {
        _entry = '';
        return;
      }
      final base = _entry.contains('.') ? _entry.split('.').first : _entry;
      final next = base + key;
      if (next.length > 5) return;
      _entry = next;
    });
  }

  void _add(int pounds) {
    final sum = _received + Money.egp(pounds);
    setState(() => _entry = sum.plain.endsWith('.00')
        ? '${sum.piasters ~/ 100}'
        : sum.plain);
  }

  void _exact(Money total) {
    setState(() => _entry = total.plain.endsWith('.00')
        ? '${total.piasters ~/ 100}'
        : total.plain);
  }

  Future<void> _confirm(Money total) async {
    final received = _received;
    if (received < total) return;
    final ticket = await ref.read(saleControllerProvider.notifier).save(
          shiftId: ref.read(shiftIdProvider),
          cashier: 'محمد',
          paid: received,
        );
    if (ticket == null || !mounted) return;
    Navigator.of(context).pop(ticket);
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final state = ref.watch(saleControllerProvider);
    final quote = state.quote;
    final total = state.grandTotal;
    final received = _received;
    final change = received - total;
    final short = received < total;

    return Container(
      padding: EdgeInsets.fromLTRB(
          16, 8, 16, 14 + MediaQuery.of(context).viewInsets.bottom),
      decoration: BoxDecoration(
        color: palette.app,
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                  color: palette.line, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text('الدفع النقدي',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: palette.ink)),
              const Spacer(),
              Text(kItems.of(quote.itemCount),
                  style: TextStyle(fontSize: 11.5, color: palette.muted)),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: palette.tonal,
              borderRadius: BorderRadius.circular(Radii.card),
            ),
            child: Row(
              children: [
                Text('المطلوب',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: palette.muted)),
                const Spacer(),
                Text(total.grouped,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                        color: palette.ink)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text('المستلم',
                  style: TextStyle(fontSize: 12.5, color: palette.muted)),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.centerRight,
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(Radii.field),
                    border: Border.all(color: palette.accent, width: 1.4),
                  ),
                  child: Row(
                    children: [
                      Text(received.isZero ? '0.00' : received.grouped,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: received.isZero
                                  ? palette.muted
                                  : palette.ink)),
                      const Spacer(),
                      Text('جنيه',
                          style:
                              TextStyle(fontSize: 11, color: palette.muted)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: short ? palette.hot : palette.tint,
              borderRadius: BorderRadius.circular(Radii.field),
            ),
            child: Row(
              children: [
                Text(short ? 'ناقص' : 'الباقي',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: short ? palette.onHot : palette.accent)),
                const Spacer(),
                Text(
                    short
                        ? (total - received).grouped
                        : (change.isZero ? '0.00' : change.grouped),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: short ? palette.onHot : palette.accent)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              for (final note in const [50, 100, 200])
                _chip('$note', onTap: () => _add(note)),
              _chip('بالضبط', onTap: () => _exact(total)),
            ],
          ),
          const SizedBox(height: 8),
          for (final line in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  for (final key in line) ...[
                    Expanded(child: _key(key)),
                    if (key != '3') const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
          Row(
            children: [
              Expanded(child: _key('مسح')),
              const SizedBox(width: 6),
              Expanded(child: _key('0')),
              const SizedBox(width: 6),
              Expanded(child: _key('00')),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: short || state.saving ? null : () => _confirm(total),
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Radii.button)),
              ),
              child: state.saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text('تم البيع · ${total.grouped}',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: palette.onAccent)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _key(String label) {
    final palette = kPalette;
    return InkWell(
        onTap: () => _tap(label),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: label == 'مسح' ? palette.tint : palette.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: palette.line.withValues(alpha: 0.7)),
          ),
          child: label == 'مسح'
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(label,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: palette.accent)),
                    const SizedBox(width: 4),
                    Icon(Icons.backspace_outlined,
                        size: 15, color: palette.accent),
                  ],
                )
              : Text(label,
                  style: TextStyle(
                      fontSize: label.length > 1 ? 14 : 19,
                      fontWeight: FontWeight.w700,
                      color: palette.ink)),
        ),
      );
  }

  Widget _chip(String label, {required VoidCallback onTap}) {
    final palette = kPalette;
    return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: palette.tint,
            borderRadius: BorderRadius.circular(Radii.pill),
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: palette.accent)),
        ),
      );
  }
}
