import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pharma_core/pharma_core.dart';

/// The same 80 mm receipt as the PDF, drawn as a widget so it can be taken as
/// a picture and sent on WhatsApp: what he hands over is what the customer
/// sees on the phone.
class ReceiptSheet extends StatelessWidget {
  const ReceiptSheet({
    super.key,
    required this.ticket,
    required this.pharmacy,
    this.phone = '',
  });

  final PosTicket ticket;
  final String pharmacy;

  /// The shop's number, when he fills it in الإعدادات. Empty means the line
  /// is not drawn at all, so nothing hangs under the name.
  final String phone;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF111827);
    const muted = Color(0xFF6B7280);
    Widget row(String right, String left, {bool strong = false}) => Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(right,
                  style: TextStyle(
                      fontSize: strong ? 12 : 10,
                      fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
                      color: ink)),
              Text(left,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                      fontSize: strong ? 12 : 10,
                      fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
                      color: ink)),
            ],
          ),
        );

    return Container(
      width: 302, // 80 mm at 96 dpi, the width of the shop's till roll.
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
      // The picture carries the app's own Arabic face, not whatever the
      // device falls back to: the image is handed to a customer.
      child: DefaultTextStyle(
        style: const TextStyle(
          fontFamily: 'IBM Plex Sans Arabic',
          fontFamilyFallback: ['SF Arabic', 'Noto Sans Arabic', 'Roboto'],
          color: ink,
        ),
        child: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(pharmacy,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: ink)),
            if (phone.trim().isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(phone.trim(),
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 10, color: muted)),
            ],
            const SizedBox(height: 3),
            Text('فاتورة رقم ${ticket.ticketNumber}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: ink)),
            Text('${receiptDate(ticket.date)} · ${ticket.time}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10, color: muted)),
            if (ticket.customerName != null &&
                ticket.customerName!.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('العميل: ${ticket.customerName!.trim()}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: ink)),
            ],
            const SizedBox(height: 8),
            const Divider(height: 1, color: muted, thickness: 0.6),
            const SizedBox(height: 8),
            for (final line in ticket.lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(line.name,
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: ink)),
                    row(receiptQty(line), line.lineTotal.plain),
                  ],
                ),
              ),
            const Divider(height: 1, color: muted, thickness: 0.6),
            const SizedBox(height: 8),
            row('الإجمالي', ticket.grandTotal.plain, strong: true),
            if (!ticket.discount.isZero)
              row('الخصم', ticket.discount.plain),
            const SizedBox(height: 4),
            row('المدفوع', ticket.paidAmount.plain),
            row('الباقي', ticket.changeAmount.plain),
            const SizedBox(height: 10),
            Text('شكراً، ${ticket.cashierName}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10, color: muted)),
          ],
        ),
        ),
      ),
    );
  }
}

/// `2026-12-18` the way he writes it: 18/12/2026.
String receiptDate(String raw) {
  final parts = raw.split('-');
  if (parts.length != 3) return raw;
  return '${parts[2]}/${parts[1]}/${parts[0]}';
}

/// `2 علبة + 3 شريط`, the same words as the paper.
String receiptQty(SaleLine line) {
  final parts = <String>[];
  if (line.packs > 0) parts.add('${line.packs} علبة');
  if (line.units > 0) parts.add('${line.units} شريط');
  return parts.join(' + ');
}

/// Takes the receipt on screen as a PNG and writes it beside the app's own
/// files, then hands the path to Android's share sheet.
Future<File> captureReceiptPng(GlobalKey boundaryKey) async {
  final boundary =
      boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
  if (boundary == null) throw StateError('receipt is not on screen');
  final image = await boundary.toImage(pixelRatio: 3);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (data == null) throw StateError('receipt did not draw');
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/receipt-${DateTime.now().millisecondsSinceEpoch}.png');
  await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
  return file;
}

/// Android's own share sheet, the one the PDF already uses.
class ReceiptSharer {
  static const MethodChannel _channel =
      MethodChannel('nour.pharmacy/share');

  Future<void> shareImage(String path, {String? text}) {
    return _channel.invokeMethod<void>('shareImage', {
      'path': path,
      if (text != null) 'text': text,
    });
  }
}

/// A picture share needs a phone: the web build has no share sheet.
bool get receiptImageSupported => Platform.isAndroid || Platform.isIOS;
