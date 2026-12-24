import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pharma_core/pharma_core.dart';

import '../../data/arabic_counts.dart';

/// A supplier's invoice as paper: the shop, the supplier, the number and the
/// date, every line with its boxes, its cost and its discount, then the
/// invoice discount and the total. Printed on the XP-233B or sent as a PDF,
/// the same page either way.
Future<Uint8List> purchasePdf(
  PurchaseInvoice invoice, {
  String pharmacy = 'صيدلية النور',
  String phone = '',
}) async {
  final regular = await _load('IBMPlexSansArabic-Regular.ttf');
  final bold = await _load('IBMPlexSansArabic-Bold.ttf');
  final doc = pw.Document();

  pw.TextStyle style(double size, {bool strong = false}) => pw.TextStyle(
      font: strong ? bold : regular, fontSize: size);

  doc.addPage(
    pw.Page(
      pageFormat: const PdfPageFormat(
        80 * PdfPageFormat.mm,
        double.infinity,
        marginAll: 4 * PdfPageFormat.mm,
      ),
      textDirection: pw.TextDirection.rtl,
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Center(
              child: pw.Text(pharmacy,
                  style: style(12, strong: true),
                  textAlign: pw.TextAlign.center)),
          if (phone.isNotEmpty)
            pw.Center(
                child: pw.Text(phone,
                    style: style(8), textAlign: pw.TextAlign.center)),
          pw.SizedBox(height: 6),
          pw.Center(
              child: pw.Text('فاتورة مورد',
                  style: style(10, strong: true),
                  textAlign: pw.TextAlign.center)),
          pw.SizedBox(height: 4),
          _row('المورد', invoice.vendorName, regular, bold),
          _row('رقم الفاتورة', invoice.invoiceCode, regular, bold),
          _row('التاريخ', '${printedDate(invoice.invoiceDate)} · ${invoice.time}',
              regular, bold),
          if (invoice.status == 'voided')
            pw.Center(
                child: pw.Text('ملغاة',
                    style: style(10, strong: true),
                    textAlign: pw.TextAlign.center)),
          pw.Divider(),
          for (final line in invoice.lines) ...[
            pw.Text(line.name, style: style(9, strong: true)),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('${line.packs} علبة × ${line.costPrice.plain}',
                    style: style(8)),
                pw.Text(line.lineTotal.plain, style: style(8)),
              ],
            ),
            if (line.discountAmount.piasters != 0)
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('خصم', style: style(7.5)),
                  pw.Text('- ${line.discountAmount.plain}', style: style(7.5)),
                ],
              ),
            pw.SizedBox(height: 2),
          ],
          pw.Divider(),
          _row('الإجمالي قبل الخصم', invoice.subtotal.plain, regular, bold),
          if (invoice.discountTotal.piasters != 0)
            _row('الخصم', '- ${invoice.discountTotal.plain}', regular, bold),
          if (invoice.extraDiscount.piasters != 0)
            _row('خصم إضافي', '- ${invoice.extraDiscount.plain}', regular, bold),
          if (invoice.taxTotal.piasters != 0)
            _row('الضريبة', invoice.taxTotal.plain, regular, bold),
          pw.SizedBox(height: 4),
          _row('الإجمالي', invoice.grandTotal.plain, regular, bold, strong: true),
        ],
      ),
    ),
  );
  return doc.save();
}

pw.Widget _row(String right, String left, pw.Font regular, pw.Font bold,
        {bool strong = false}) =>
    pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(right,
            style: pw.TextStyle(
                font: strong ? bold : regular, fontSize: strong ? 10 : 8.5)),
        pw.Text(left,
            style: pw.TextStyle(
                font: strong ? bold : regular, fontSize: strong ? 10 : 8.5)),
      ],
    );

Future<pw.Font> _load(String file) async {
  final data = await rootBundle.load('assets/fonts/$file');
  return pw.Font.ttf(data);
}
