import 'dart:convert';

import 'package:barcode/barcode.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'barcode_fit.dart';
import 'label_template.dart' show BarcodeSymbology;

/// What the bar on a document carries. Different from the label's list because
/// a receipt has a number and a total, not an item code.
enum DocBarcodeEncode { number, name, total, custom }

/// The barcode on anything the phone itself draws: the receipt, a printed
/// invoice, a label sheet. Not the label the printer draws — there the printer's
/// own BARCODE command does it — but wherever the paper comes out of the
/// phone's PDF, this is what puts the bar on it.
///
/// It is the same set of choices as the label editor, on purpose: what it
/// carries, which symbology, how tall, how much white beside it, whether the
/// code is written under it, and whether it appears at all.
class DocBarcode {
  const DocBarcode({
    this.on = true,
    this.encode = DocBarcodeEncode.number,
    this.symbology = BarcodeSymbology.code128,
    this.heightMm = 12,
    this.quietZoneMm = 3,
    this.showText = true,
  });

  final bool on;
  final DocBarcodeEncode encode;
  final BarcodeSymbology symbology;
  final double heightMm;
  final double quietZoneMm;
  final bool showText;

  DocBarcode copyWith({
    bool? on,
    DocBarcodeEncode? encode,
    BarcodeSymbology? symbology,
    double? heightMm,
    double? quietZoneMm,
    bool? showText,
  }) =>
      DocBarcode(
        on: on ?? this.on,
        encode: encode ?? this.encode,
        symbology: symbology ?? this.symbology,
        heightMm: heightMm ?? this.heightMm,
        quietZoneMm: quietZoneMm ?? this.quietZoneMm,
        showText: showText ?? this.showText,
      );

  Map<String, dynamic> toJson() => {
        'on': on,
        'encode': encode.name,
        'symbology': symbology.name,
        'heightMm': heightMm,
        'quietZoneMm': quietZoneMm,
        'showText': showText,
      };

  static DocBarcode fromJson(Map<String, dynamic> json) => DocBarcode(
        on: json['on'] != false,
        encode: DocBarcodeEncode.values.firstWhere(
            (e) => e.name == json['encode'],
            orElse: () => DocBarcodeEncode.number),
        symbology: BarcodeSymbology.values.firstWhere(
            (e) => e.name == json['symbology'],
            orElse: () => BarcodeSymbology.code128),
        heightMm: (json['heightMm'] as num?)?.toDouble() ?? 12,
        quietZoneMm: (json['quietZoneMm'] as num?)?.toDouble() ?? 3,
        showText: json['showText'] != false,
      );

  static DocBarcode decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const DocBarcode();
    try {
      final data = jsonDecode(raw);
      if (data is Map<String, dynamic>) return DocBarcode.fromJson(data);
    } catch (_) {
      // A setting he never wrote, or one that got cut: the default is safe.
    }
    return const DocBarcode();
  }

  String encodeAsString() => jsonEncode(toJson());
}

/// What the bar carries on a receipt: the ticket number, the customer's name,
/// the total, or a line of his own. A bar cannot hold Arabic, so the name is
/// written as its Latin letters when there are any, and refused when there are
/// not.
String docBarcodeValue(
  DocBarcode spec, {
  required String number,
  required String total,
  required String name,
  String custom = '',
}) {
  switch (spec.encode) {
    case DocBarcodeEncode.number:
      return number;
    case DocBarcodeEncode.total:
      return total.replaceAll(RegExp(r'[^0-9.]'), '');
    case DocBarcodeEncode.name:
      return _latin(name);
    case DocBarcodeEncode.custom:
      return custom;
  }
}

String _latin(String text) =>
    text.replaceAll(RegExp(r'[^\x20-\x7E]'), '').trim();

/// The symbology the PDF package draws for this spec, or null when the value
/// cannot be carried — a bar no scanner can read is worse than no bar.
Barcode? docBarcodeType(BarcodeSymbology symbology, String value) {
  if (value.isEmpty) return null;
  // A real EAN-13 is drawn as EAN-13 whatever was asked for: it fits the paper
  // where a Code 128 of the same digits would not.
  symbology = symbologyFor(value, symbology);
  switch (symbology) {
    case BarcodeSymbology.itf:
      final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
      return digits.length >= 2 && digits.length == value.length
          ? Barcode.itf()
          : null;
    case BarcodeSymbology.code128:
      return Barcode.code128();
    case BarcodeSymbology.ean13:
      return RegExp(r'^\d{12,13}$').hasMatch(value) ? Barcode.ean13() : null;
    case BarcodeSymbology.code39:
      return RegExp(r'^[0-9A-Z\-\. \$/+%]+$').hasMatch(value)
          ? Barcode.code39()
          : null;
  }
}

/// The bar as a PDF widget: the bars, and the code under them when he wants it.
pw.Widget docBarcodeWidget(
  DocBarcode spec, {
  required String value,
  required pw.Font font,
  PdfColor color = PdfColors.black,
}) {
  final type = docBarcodeType(spec.symbology, value);
  if (!spec.on || type == null) return pw.SizedBox();
  final height = spec.heightMm * PdfPageFormat.mm;
  final quiet = spec.quietZoneMm * PdfPageFormat.mm;
  // The bar is drawn at a width of its own: a painter that waits to be told
  // how wide it is draws nothing, and the paper comes out blank.
  final width = 42 * PdfPageFormat.mm;
  final data = type.make(value, width: width, height: height);
  return pw.Padding(
    padding: pw.EdgeInsets.symmetric(vertical: 3, horizontal: quiet),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.SizedBox(
          width: width,
          height: height,
          child: pw.CustomPaint(
            painter: (canvas, size) {
              canvas.setColor(color);
              for (final element in data) {
                if (element is! BarcodeBar) continue;
                if (!element.black) continue;
                canvas
                  ..drawRect(
                    size.x * element.left,
                    size.y * element.top,
                    size.x * element.width,
                    size.y * element.height,
                  )
                  ..fillPath();
              }
            },
          ),
        ),
        if (spec.showText)
          pw.Text(value,
              style: pw.TextStyle(font: font, fontSize: 8, color: color)),
      ],
    ),
  );
}
