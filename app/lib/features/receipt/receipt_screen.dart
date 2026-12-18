import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/arabic_counts.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import 'receipt_pdf.dart';

/// The ticket as it is handed over: one figure, then the lines, then the
/// money walk. Reached straight after a sale is saved, never edited here.
class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen({super.key, required this.ticket});

  final PosTicket ticket;

  String _qty(SaleLine line) {
    final parts = <String>[];
    if (line.packs > 0) parts.add(kBoxes.of(line.packs));
    if (line.units > 0) parts.add('${line.units} شريط');
    return parts.join(' + ');
  }

  /// The same XP-233B path the labels go through: the ticket as an 80 mm page
  /// handed to Android's print service.
  Future<void> _print() async {
    final bytes = await receiptPdf(ticket);
    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: 'receipt-${ticket.ticketNumber}',
    );
  }

  /// WhatsApp takes a picture, not a PDF, so the page is drawn and sent as a
  /// PNG — the way he already sends receipts from the desktop app.
  Future<void> _share(BuildContext context) async {
    final bytes = await receiptPdf(ticket);
    Uint8List? png;
    await for (final page in Printing.raster(bytes, dpi: 220)) {
      png = await page.toPng();
      break;
    }
    if (png == null) return;
    await Share.shareXFiles(
      [
        XFile.fromData(
          png,
          mimeType: 'image/png',
          name: 'receipt-${ticket.ticketNumber}.png',
        ),
      ],
      text: 'فاتورة #${ticket.ticketNumber} · ${ticket.grandTotal.grouped}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.go('/home'),
                    icon: const Icon(Icons.arrow_forward_ios, size: 18),
                    color: palette.ink,
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('تم الدفع',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: palette.ink,
                            letterSpacing: -0.6,
                          )),
                      Text(
                        'فاتورة #${ticket.ticketNumber} · ${ticket.time}',
                        style: TextStyle(fontSize: 11.5, color: palette.muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                children: [
                  Panel(
                    tonal: true,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 20),
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: palette.tint,
                            borderRadius: BorderRadius.circular(32),
                          ),
                          child: Icon(Icons.check_rounded,
                              size: 30, color: palette.accent),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          ticket.grandTotal.grouped,
                          style: TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -1.6,
                            color: palette.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'مدفوع نقداً · الباقي ${ticket.changeAmount.grouped}',
                          style:
                              TextStyle(fontSize: 11.5, color: palette.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  InsetList(
                    children: [
                      for (final line in ticket.lines)
                        InsetRow(
                          title: line.name,
                          subtitle:
                              '${_qty(line)} × ${line.salesPrice.grouped}',
                          trailing: Text(
                            line.lineTotal.grouped,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: palette.ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                        ),
                      InsetRow(
                        title: 'الإجمالي',
                        subtitle: kItems.of(ticket.lines.length),
                        trailing: Text(
                          ticket.subtotal.grouped,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: palette.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      if (!ticket.discount.isZero)
                        InsetRow(
                          title: 'الخصم',
                          trailing: Text(
                            '-${ticket.discount.grouped}',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: palette.onHot,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                        ),
                      InsetRow(
                        title: 'المطلوب',
                        subtitle: 'بعد الخصم',
                        trailing: Text(
                          ticket.grandTotal.grouped,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: palette.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      InsetRow(
                        title: 'المدفوع',
                        subtitle: ticket.paymentMethod,
                        trailing: Text(
                          ticket.paidAmount.grouped,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: palette.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      InsetRow(
                        title: 'الباقي',
                        subtitle: 'تم تسليمه',
                        trailing: Text(
                          ticket.changeAmount.grouped,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: palette.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _print,
                      icon: const Icon(Icons.print_outlined, size: 18),
                      label: const Text('طباعة'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(Sizes.ghostButton),
                        side: BorderSide(color: palette.line),
                        foregroundColor: palette.ink,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Radii.button),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _share(context),
                      icon: const Icon(Icons.share_outlined, size: 18),
                      label: const Text('مشاركة'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(Sizes.ghostButton),
                        side: BorderSide(color: palette.line),
                        foregroundColor: palette.ink,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Radii.button),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => context.go('/sale'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(Sizes.ghostButton),
                        side: BorderSide(color: palette.line),
                        foregroundColor: palette.accent,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(Radii.button),
                        ),
                      ),
                      child: const Text('بيع جديد'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => context.go('/home'),
                      child: const Text('الرئيسية'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
