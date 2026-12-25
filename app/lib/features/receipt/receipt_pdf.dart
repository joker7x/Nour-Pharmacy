import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pharma_core/pharma_core.dart';

import '../../data/arabic_counts.dart';
import '../../data/doc_barcode.dart';

/// The ticket as paper: 80 mm wide, the width of the shop's till roll, so what
/// he prints or sends is what he hands over.
Future<Uint8List> receiptPdf(
  PosTicket ticket, {
  String pharmacy = 'صيدلية النور',
  String phone = '',
  DocBarcode barcode = const DocBarcode(),
  Set<int> oversold = const {},
}) async {
  final regular = await _load('IBMPlexSansArabic-Regular.ttf');
  final bold = await _load('IBMPlexSansArabic-Bold.ttf');
  final doc = pw.Document();

  pw.Widget row(String right, String left, {bool strong = false}) =>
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

  doc.addPage(
    pw.Page(
      pageFormat: const PdfPageFormat(
        80 * PdfPageFormat.mm,
        double.infinity,
        marginAll: 4 * PdfPageFormat.mm,
      ),
      build: (context) => pw.Directionality(
        textDirection: pw.TextDirection.rtl,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Center(
              child: pw.Text(pharmacy,
                  style: pw.TextStyle(font: bold, fontSize: 14)),
            ),
            if (phone.trim().isNotEmpty) ...[
              pw.SizedBox(height: 1),
              pw.Center(
                child: pw.Text(phone.trim(),
                    style: pw.TextStyle(font: regular, fontSize: 8.5)),
              ),
            ],
            pw.SizedBox(height: 2),
            pw.Center(
              child: pw.Text('فاتورة رقم ${ticket.ticketNumber}',
                  style: pw.TextStyle(font: regular, fontSize: 9)),
            ),
            pw.Center(
              child: pw.Text('${printedDate(ticket.date)} · ${ticket.time}',
                  style: pw.TextStyle(font: regular, fontSize: 8.5)),
            ),
            if (ticket.customerName != null &&
                ticket.customerName!.trim().isNotEmpty) ...[
              pw.SizedBox(height: 3),
              pw.Center(
                child: pw.Text('العميل: ${ticket.customerName!.trim()}',
                    style: pw.TextStyle(font: bold, fontSize: 9)),
              ),
            ],
            pw.SizedBox(height: 6),
            pw.Divider(borderStyle: pw.BorderStyle.dashed, height: 6),
            for (final line in ticket.lines)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 3),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                  children: [
                    pw.Text(line.name,
                        style: pw.TextStyle(font: bold, fontSize: 9)),
                    // The quantity and the price beside it are always the
                    // same unit: boxes with the box price, strips with the
                    // strip price. A customer reading «2 شريط × 87.50» would
                    // be right to argue.
                    row(
                      receiptLineText(line),
                      line.lineTotal.plain,
                    ),
                  ],
                ),
              ),
            pw.Divider(borderStyle: pw.BorderStyle.dashed, height: 6),
            row('الإجمالي', ticket.grandTotal.plain, strong: true),
            if (!ticket.discount.isZero) row('الخصم', ticket.discount.plain),
            pw.SizedBox(height: 4),
            row('المدفوع', ticket.paidAmount.plain),
            row('الباقي', ticket.changeAmount.plain),
            // The bar he asked for, drawn by the phone from the same encoder
            // as the label screen's preview, and left out entirely when he
            // turned it off or the value cannot be carried.
            docBarcodeWidget(
              barcode,
              value: docBarcodeValue(
                barcode,
                number: ticket.ticketNumber,
                total: ticket.grandTotal.plain,
                name: ticket.customerName ?? '',
              ),
              font: regular,
            ),
            // A line of the ticket went past the shelf. Small, on the shop's
            // copy, so it is not read as something the customer owes.
            if (oversold.isNotEmpty) ...[
              pw.SizedBox(height: 6),
              pw.Text('تنبيه للمخزن: بعت أكتر من الرصيد',
                  style: pw.TextStyle(font: regular, fontSize: 7.5)),
            ],
            pw.SizedBox(height: 8),
            pw.Center(
              child: pw.Text('شكراً، ${ticket.cashierName}',
                  style: pw.TextStyle(font: regular, fontSize: 8)),
            ),
          ],
        ),
      ),
    ),
  );
  return doc.save();
}

/// `2026-12-18` the way he writes it: 18/12/2026.


/// The price of the unit the quantity is counted in.
/// The price one of the units on the line was sold for: the box price when
/// boxes went out, the strip price when strips did. It is what the line's
/// money divides into, so the receipt multiplies out.
Money receiptUnitPrice(SaleLine line) =>
    line.packs > 0 ? line.salesPrice : line.unitPrice;

/// `2 علبة × 87.50` — the count, the unit it was counted in, and the price of
/// that one unit, so every line on the paper multiplies out to its total.
String receiptLineText(SaleLine line) =>
    '${receiptQty(line)} × ${receiptUnitPrice(line).plain}';

String receiptQty(SaleLine line) {
  final parts = <String>[];
  if (line.packs > 0) parts.add('${line.packs} علبة');
  if (line.units > 0) parts.add('${line.units} شريط');
  return parts.join(' + ');
}

Future<pw.Font> _load(String file) async {
  final data = await rootBundle.load('assets/fonts/$file');
  return pw.Font.ttf(data);
}
