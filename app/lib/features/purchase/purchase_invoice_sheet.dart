import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/arabic_counts.dart';
import '../../data/expiry_text.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';

/// One supplier invoice as it was saved: the lines he can check against the
/// paper, with the boxes, the loose units, the price, the line total, the
/// expiry and the bonus that came with it.
/// Returns 'edit' or 'print' when he asked for one from inside the invoice,
/// null when he just closed it. Voiding stays in the row's own menu.
Future<String?> showPurchaseInvoice(
    BuildContext context, PurchaseInvoice invoice) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: kPalette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (_) => _InvoiceSheet(invoice: invoice),
  );
}

class _InvoiceSheet extends StatelessWidget {
  const _InvoiceSheet({required this.invoice});

  final PurchaseInvoice invoice;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final boxes = invoice.lines.fold(0, (sum, line) => sum + line.packs);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 14, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                context.push('/invoice-labels', extra: invoice);
              },
              icon: const Icon(Icons.print_rounded, size: 18),
              label: const Text('لواصق الفاتورة',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 8),
          // The two things he does to an invoice he is looking at, without
          // leaving it for the row's menu.
          Row(
            children: [
              if (invoice.status != 'voided') ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop('edit'),
                    icon: const Icon(Icons.edit_rounded, size: 18),
                    label: const Text('تعديل الفاتورة',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pop('print'),
                  icon: const Icon(Icons.print_rounded, size: 18),
                  label: const Text('طباعة الفاتورة',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('فاتورة رقم ${invoice.invoiceCode}',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: palette.ink)),
              const Spacer(),
              IconButton(
                tooltip: 'إغلاق',
                icon: Icon(Icons.close_rounded, size: 20, color: palette.muted),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          Text(
            '${invoice.vendorName} · ${invoice.invoiceDate} · '
            '${kBoxes.of(boxes)} · ${invoice.status == 'returned' ? 'مرتجعة' : 'مستلمة'}',
            style: TextStyle(fontSize: 11.5, color: palette.muted),
          ),
          const SizedBox(height: 10),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: invoice.lines.length,
              separatorBuilder: (_, __) =>
                  Divider(height: 1, color: palette.line),
              itemBuilder: (context, i) {
                final line = invoice.lines[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(line.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: palette.ink)),
                          ),
                          const SizedBox(width: 10),
                          Text(line.lineTotal.grouped,
                              style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: palette.ink,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ])),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          kBoxes.of(line.packs),
                          if (line.units > 0) kStrips.of(line.units),
                          if (line.bonus > 0) 'بونص ${kBoxes.of(line.bonus)}',
                          'سعر الصيدلي ${line.costPrice.grouped}',
                          if (line.expiryDate.isNotEmpty)
                            'صلاحية ${expiryLabel(line.expiryDate)}',
                        ].join(' · '),
                        style: TextStyle(fontSize: 10.5, color: palette.muted),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const Divider(height: 18),
          Row(
            children: [
              Text('الإجمالي',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: palette.ink)),
              const Spacer(),
              MoneyText(invoice.grandTotal, size: 16),
            ],
          ),
        ],
      ),
    );
  }
}
