import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/arabic_counts.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/sub_page.dart';
import 'sale_controller.dart';

/// 03 — الدفع النقدي: what the customer owes, what they handed over, what goes
/// back, and one keypad. The sale is saved here, once, with the cash that was
/// actually taken, so the receipt and the shift drawer agree with the hand.
class CashScreen extends ConsumerStatefulWidget {
  const CashScreen({super.key});

  @override
  ConsumerState<CashScreen> createState() => _CashScreenState();
}

class _CashScreenState extends ConsumerState<CashScreen> {
  /// What was typed on the keypad, in pounds. Empty means nothing handed over
  /// yet; `بالضبط` fills it with the exact amount.
  String _entry = '';

  Money get _received {
    if (_entry.isEmpty) return Money.zero;
    return Money.tryParse(_entry) ?? Money.zero;
  }

  void _tap(String key) {
    setState(() {
      if (key == 'مسح') {
        _entry = '';
        return;
      }
      // Typing after an exact amount carries on in whole pounds.
      final base = _entry.contains('.') ? _entry.split('.').first : _entry;
      final next = base + key;
      // 9,999 pounds is far more than any single ticket at this counter; the
      // guard only stops a held key from building a number nothing can read.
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
    final controller = ref.read(saleControllerProvider.notifier);
    final ticket = await controller.save(
      shiftId: ref.read(shiftIdProvider),
      cashier: 'محمد',
      paid: received,
    );
    if (ticket == null || !mounted) return;
    context.go('/receipt', extra: ticket);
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

    if (quote.isEmpty) {
      return SubPage(
        title: 'الدفع النقدي',
        subtitle: 'مفيش بيع مفتوح',
        back: '/sale',
        body: Center(
          child: Text('ابدأ بيع من نقطة البيع',
              style: TextStyle(fontSize: 14, color: palette.muted)),
        ),
      );
    }

    return SubPage(
      title: 'الدفع النقدي',
      subtitle: 'فاتورة · ${kItems.of(quote.itemCount)}',
      back: '/sale',
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _totalRow('الإجمالي · ${kItems.of(quote.itemCount)}',
              quote.subtotal.grouped),
          if (!state.discountTotal.isZero)
            _totalRow('الخصم', '-${state.discountTotal.grouped}',
                color: palette.danger),
          const SizedBox(height: 4),
          Container(height: 1, color: palette.line),
          const SizedBox(height: 6),
          _totalRow('المطلوب', total.grouped, bold: true),
          _totalRow(
            short ? 'ناقص' : 'الباقي',
            short
                ? (total - received).grouped
                : (change.isZero ? '0.00' : change.grouped),
            color: short ? palette.danger : palette.ink,
            bold: !short,
          ),
          const SizedBox(height: 10),
          PageAction(
            label: short
                ? 'المستلم أقل من المطلوب'
                : 'تأكيد الدفع · ${total.grouped}',
            icon: Icons.check,
            busy: state.saving,
            onPressed: short || state.saving ? null : () => _confirm(total),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: Panel(
              tonal: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('المطلوب نقداً',
                      style: TextStyle(fontSize: 12, color: palette.muted)),
                  const SizedBox(height: 2),
                  Text(
                    total.grouped,
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w700,
                      color: palette.ink,
                      letterSpacing: -1.6,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: palette.line)),
              ),
              child: Row(
                children: [
                  _figure('المستلم',
                      received.isZero ? '—' : received.grouped),
                  _figure('الباقي للعميل',
                      short ? '—' : (change.isZero ? '0.00' : change.grouped)),
                  _figure('الإجمالي', quote.subtotal.grouped),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: SectionTitle(
              'فئات سريعة',
              trailing: InkWell(
                onTap: () => _exact(total),
                child: Text('بالضبط ${total.grouped}',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: palette.accent)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final note in const [50, 100, 200])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: OutlinedButton(
                        onPressed: () => _add(note),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: palette.line),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(Radii.field),
                          ),
                          minimumSize: const Size.fromHeight(44),
                        ),
                        child: Text('$note',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: palette.ink,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ])),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Column(
                children: [
                  for (final row in const [
                    ['1', '2', '3'],
                    ['4', '5', '6'],
                    ['7', '8', '9'],
                    ['00', '0', 'مسح'],
                  ])
                    Expanded(
                      child: Row(
                        children: [
                          for (final key in row)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(3),
                                child: _key(key),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _key(String key) {
    final palette = kPalette;
    final dim = key == '00' || key == 'مسح';
    return Material(
      color: dim ? palette.tint : palette.surface,
      borderRadius: BorderRadius.circular(Radii.field),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.field),
        onTap: () => _tap(key),
        child: Center(
          child: Text(
            key,
            style: TextStyle(
              fontSize: key == 'مسح' ? 15 : 22,
              fontWeight: FontWeight.w600,
              color: dim ? palette.muted : palette.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }

  Widget _figure(String label, String value) {
    final palette = kPalette;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: palette.muted)),
          const SizedBox(height: 3),
          Text(
            value,
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: palette.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _totalRow(String label, String value,
      {Color? color, bool bold = false}) {
    final palette = kPalette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(label,
              style: TextStyle(fontSize: 12.5, color: palette.muted)),
          const Spacer(),
          Text(
            value,
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontSize: bold ? 16 : 13,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              color: color ?? palette.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
