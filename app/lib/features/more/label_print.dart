import 'dart:typed_data';
import '../../data/arabic_counts.dart';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pharma_core/pharma_core.dart';
import 'package:printing/printing.dart';

/// The label itself: 38 x 25 mm, the size his printer takes and the desktop
/// app prints on, the pharmacy at the top, the item name, the
/// barcode of its own code and the public price. Drawn once and handed to
/// Android's own print service, which is what reaches the XP-233B.
Future<Uint8List> labelPdf({
  required Item item,
  required int copies,
  String pharmacy = 'صيدلية النور',
  pw.Font? arabic,
  pw.Font? arabicBold,
}) async {
  final regular = arabic ?? await _load('IBMPlexSansArabic-Regular.ttf');
  final bold = arabicBold ?? await _load('IBMPlexSansArabic-Bold.ttf');
  final doc = pw.Document();
  final page = PdfPageFormat(38 * PdfPageFormat.mm, 25 * PdfPageFormat.mm,
      marginAll: 1.5 * PdfPageFormat.mm);
  final expiry = _expiry(item.expiryDate);
  final name = item.parts > 1
      ? '${item.name} · ${partsInBox(item.parts, form: item.form)}'
      : item.name;

  for (var i = 0; i < copies; i++) {
    doc.addPage(
      pw.Page(
        pageFormat: page,
        build: (context) => pw.Directionality(
          textDirection: pw.TextDirection.rtl,
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(pharmacy,
                  textDirection: pw.TextDirection.rtl,
                  style: pw.TextStyle(
                      font: regular,
                      fontSize: 5.5,
                      color: PdfColors.grey700)),
              pw.SizedBox(height: 0.8),
              pw.Text(name,
                  textDirection: pw.TextDirection.rtl,
                  textAlign: pw.TextAlign.center,
                  maxLines: 2,
                  style: pw.TextStyle(
                      font: bold, fontSize: 6.8, lineSpacing: 1)),
              pw.SizedBox(height: 0.9),
              pw.BarcodeWidget(
                barcode: pw.Barcode.code128(),
                data: item.itemCode,
                width: 32 * PdfPageFormat.mm,
                height: 5.2 * PdfPageFormat.mm,
                drawText: true,
                textStyle: pw.TextStyle(font: regular, fontSize: 4.5),
              ),
              pw.SizedBox(height: 0.6),
              pw.Text('${item.salesPrice.grouped} جم',
                  textDirection: pw.TextDirection.rtl,
                  style: pw.TextStyle(
                      font: bold, fontSize: 9.5, lineSpacing: 1)),
              if (expiry.isNotEmpty)
                pw.Text('صلاحية $expiry',
                    textDirection: pw.TextDirection.rtl,
                    style: pw.TextStyle(font: regular, fontSize: 4.5)),
            ],
          ),
        ),
      ),
    );
  }
  return doc.save();
}

Future<pw.Font> _load(String file) async {
  final data = await rootBundle.load('assets/fonts/$file');
  return pw.Font.ttf(data);
}

/// Hands the labels to the platform print service. Returns null when a job was
/// sent, or a short Arabic sentence saying why nothing was printed, so the
/// screen can say it plainly instead of pretending.
Future<String?> printLabels({
  required Item item,
  required int copies,
  String pharmacy = 'صيدلية النور',
}) async {
  try {
    final bytes =
        await labelPdf(item: item, copies: copies, pharmacy: pharmacy);
    await Printing.layoutPdf(
      name: 'label-${item.itemCode}',
      onLayout: (_) => bytes,
    );
    return null;
  } catch (error) {
    return 'مفيش طابعة متاحة: شغّل XP-233B ووصّلها، وبعدين جرّب تاني';
  }
}

String _expiry(String iso) {
  final parts = iso.split('-');
  if (parts.length >= 2) return '${parts[1]}/${parts[0]}';
  return iso;
}
