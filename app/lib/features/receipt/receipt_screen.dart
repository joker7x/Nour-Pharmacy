import '../../data/error_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:printing/printing.dart';

import '../../data/arabic_counts.dart';
import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/states.dart';
import '../../data/doc_barcode.dart';
import 'receipt_pdf.dart';
import 'receipt_png.dart';

/// The menu on the receipt itself, drawn but not live.
///
/// He reaches a ticket from الرئيسية, holds the paper, and the only controls
/// on that screen are print and share. The way to return or void it exists on
/// the invoices list behind a dot the size of a grain. This puts the same door
/// where the paper is. It goes in only when he has seen the picture and said
/// yes, so it is compiled out of every build he is given: render it with
/// `--dart-define=receiptMenu=true`.
const bool kReceiptMenu = bool.fromEnvironment('receiptMenu', defaultValue: true);

/// The ticket as it is handed over: one figure, then the lines, then the
/// money walk. Reached straight after a sale is saved, never edited here.
class ReceiptScreen extends ConsumerStatefulWidget {
  const ReceiptScreen({super.key, required this.ticket});

  final PosTicket ticket;

  @override
  ConsumerState<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends ConsumerState<ReceiptScreen> {
  /// A refusal that stays on the screen: he tried to return an invoice that
  /// was already returned, and nothing changed.
  String? _notice;

  /// The receipt as a picture: the 80 mm sheet is drawn off the side of the
  /// screen and taken with toImage, so the PNG is the same receipt as the
  /// paper, not a screenshot of the app.
  final GlobalKey _sheetKey = GlobalKey();
  String _shop = 'الصيدلية';

  /// The shop's number, empty until he fills it in الإعدادات.
  String _phone = '';

  /// Items on this ticket that went past the shelf when it was rung. The sale
  /// stood; the ticket says which line did it.
  Set<int> _oversold = const {};

  /// The ticket as it is shown and printed. The lines keep the name that was
  /// saved with the sale; an older sale saved the catalogue's English name, so
  /// the Arabic one is put back here, on the copy the customer reads.
  late PosTicket _shown = widget.ticket;

  PosTicket get ticket => _shown;

  static final RegExp _arabic = RegExp(r'[\u0600-\u06FF]');

  Future<void> _arabicNames() async {
    final store = ref.read(storeProvider);
    final lines = <SaleLine>[];
    var changed = false;
    for (final line in widget.ticket.lines) {
      if (_arabic.hasMatch(line.name)) {
        lines.add(line);
        continue;
      }
      final item = await store.itemById(line.itemId);
      final arabic = (item?.nameAr ?? '').trim();
      if (arabic.isEmpty) {
        lines.add(line);
        continue;
      }
      changed = true;
      lines.add(SaleLine(
        id: line.id,
        itemId: line.itemId,
        name: arabic,
        itemCode: line.itemCode,
        parts: line.parts,
        packs: line.packs,
        units: line.units,
        salesPrice: line.salesPrice,
        unitPrice: line.unitPrice,
        discountBasisPoints: line.discountBasisPoints,
        subtotal: line.subtotal,
        discount: line.discount,
        lineTotal: line.lineTotal,
        expiryDate: line.expiryDate,
        costPrice: line.costPrice,
      ));
    }
    if (!changed || !mounted) return;
    final t = widget.ticket;
    setState(() => _shown = PosTicket(
          id: t.id,
          ticketNumber: t.ticketNumber,
          type: t.type,
          date: t.date,
          time: t.time,
          createdAt: t.createdAt,
          shiftId: t.shiftId,
          cashierName: t.cashierName,
          lines: lines,
          subtotal: t.subtotal,
          discount: t.discount,
          grandTotal: t.grandTotal,
          paidAmount: t.paidAmount,
          changeAmount: t.changeAmount,
          paymentMethod: t.paymentMethod,
          status: t.status,
          customerName: t.customerName,
          customerPhone: t.customerPhone,
          deliveryAddress: t.deliveryAddress,
          deliveryFee: t.deliveryFee,
          originalTicketId: t.originalTicketId,
          rev: t.rev,
        ));
  }

  @override
  void initState() {
    super.initState();
    _loadShop();
    _loadOversold();
    _arabicNames();
  }

  /// Finds the oversell notes written for this very ticket, by its number.
  Future<void> _loadOversold() async {
    final store = ref.read(storeProvider);
    final day = formatDate(DateTime.parse(ticket.createdAt));
    final notes = await store.shortageNotesBetween(day, day);
    final hit = <int>{};
    for (final note in notes) {
      if (note.source != 'oversell') continue;
      final id = note.itemId;
      if (id == null) continue;
      if ((note.note ?? '').trim() != 'فاتورة #${ticket.ticketNumber}') continue;
      hit.add(id);
    }
    if (!mounted) return;
    setState(() => _oversold = hit);
  }

  Future<void> _loadShop() async {
    final values = await ref.read(storeProvider).appSettings();
    if (!mounted) return;
    setState(() {
      _shop = values['shop_name'] ?? 'الصيدلية';
      _phone = values['shop_phone'] ?? '';
    });
  }

  /// The shop's own name, the one he typed in الإعدادات.
  Future<Map<String, String>> _shopValues() async {
    final values = await ref.read(storeProvider).appSettings();
    return {
      'name': values['shop_name'] ?? 'الصيدلية',
      'phone': values['shop_phone'] ?? '',
    };
  }


  /// The receipt as a picture, sent through Android's share sheet.
  Future<void> _shareImage() async {
    try {
      final file = await captureReceiptPng(_sheetKey);
      await ReceiptSharer().shareImage(
        file.path,
        text: 'فاتورة رقم ${ticket.ticketNumber} · ${ticket.grandTotal.grouped}',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ماحصلش المشاركة — ${plainError(error)}')),
      );
    }
  }

  String _qty(SaleLine line) {
    final parts = <String>[];
    if (line.packs > 0) parts.add(kBoxes.of(line.packs));
    if (line.units > 0) parts.add('${line.units} شريط');
    return parts.join(' + ');
  }

  /// The same XP-233B path the labels go through: the ticket as an 80 mm page
  /// handed to Android's print service.
  Future<void> _print() async {
    final values = await _shopValues();
    final barcode = DocBarcode.decode(values['barcode.receipt']);
    final bytes = await receiptPdf(
      ticket,
      pharmacy: values['name']!,
      phone: values['phone']!,
      barcode: barcode,
      oversold: _oversold,
    );
    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: 'receipt-${ticket.ticketNumber}',
    );
  }

  /// Sends the receipt through Android's own share sheet: the same page that
  /// goes to the printer, so what he sends is what he hands over.
  Future<void> _share() async {
    final values = await _shopValues();
    final barcode = DocBarcode.decode(values['barcode.receipt']);
    final bytes = await receiptPdf(
      ticket,
      pharmacy: values['name']!,
      phone: values['phone']!,
      barcode: barcode,
      oversold: _oversold,
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'receipt-${ticket.ticketNumber}.pdf',
    );
  }

  /// The same sheet the invoices list opens, on the screen he is actually
  /// holding: the ticket's own number and money, then the way to edit it, to
  /// name the customer, to take it back, or to cancel it.
  Future<void> _actions() async {
    final palette = kPalette;
    final done = ticket.status == 'returned'
        ? 'مرتجعة خلاص'
        : ticket.status == 'voided'
            ? 'ملغاة خلاص'
            : null;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: Row(
                children: [
                  Text('فاتورة رقم ${ticket.ticketNumber}',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                  const Spacer(),
                  Text(ticket.grandTotal.grouped,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                ],
              ),
            ),
            if (done == null) _sheetRow(sheetContext, 'تعديل الفاتورة', 'edit'),
            if (done == null)
              _sheetRow(sheetContext, 'اسم العميل على الفاتورة', 'customer'),
            if (done == null) _sheetRow(sheetContext, 'مرتجع', 'return'),
            if (done == null) _sheetRow(sheetContext, 'إلغاء الفاتورة', 'void'),
            if (done != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 8),
                child: Row(children: [
                  Text(done,
                      style: TextStyle(fontSize: 12.5, color: palette.muted)),
                ]),
              ),
            _sheetRow(sheetContext, 'رجوع', 'cancel'),
          ],
        ),
      ),
    );
    if (!mounted || choice == null || choice == 'cancel') return;
    switch (choice) {
      case 'edit':
        await context.push('/sale', extra: ticket);
      case 'return':
        final ok = await _confirm(
          'مرتجع فاتورة رقم ${ticket.ticketNumber}؟',
          'البضاعة ترجع للمخزن والمبلغ ${ticket.grandTotal.grouped} '
              'يتسجل مرتجع على اليوم.',
        );
        if (!ok || !mounted) return;
        try {
          await ref.read(returnSaleProvider)(ticket.id);
        } on StateError {
          if (!mounted) return;
          setState(() => _notice = 'الفاتورة دي مرتجعة قبل كده — مفيش حاجة اتغيرت');
        }
      case 'void':
        final ok = await _confirm(
          'إلغاء فاتورة رقم ${ticket.ticketNumber}؟',
          'البضاعة ترجع للمخزن والفاتورة تفضل في الأرشيف مكتوب عليها ملغاة.',
        );
        if (!ok || !mounted) return;
        await ref.read(voidSaleProvider)(ticket.id);
      case 'customer':
        await context.push('/invoices');
    }
    if (!mounted) return;
    context.go('/invoices');
  }

  Widget _sheetRow(BuildContext context, String label, String value) {
    final palette = kPalette;
    return InkWell(
      onTap: () => Navigator.of(context).pop(value),
      child: Container(
        width: double.infinity,
        height: 54,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: palette.line)),
        ),
        child: Text(label,
            textAlign: TextAlign.end,
            style: TextStyle(fontSize: 14.5, color: palette.ink)),
      ),
    );
  }

  Future<bool> _confirm(String title, String body) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kPalette.surface,
        title: Text(title,
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: kPalette.ink)),
        content:
            Text(body, style: TextStyle(fontSize: 13, color: kPalette.muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('رجوع',
                style: TextStyle(fontSize: 14, color: kPalette.ink)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('تأكيد',
                style: TextStyle(fontSize: 14, color: kPalette.accent)),
          ),
        ],
      ),
    );
    return answer == true;
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
        child: Column(
          children: [
            if (_notice != null)
              ErrorCard(
                message: _notice!,
                onRetry: () => setState(() => _notice = null),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.go('/home'),
                    icon: const Icon(Icons.arrow_forward_ios_rounded, size: 18),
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
                        'فاتورة رقم ${ticket.ticketNumber} · ${ticket.time}',
                        style: TextStyle(fontSize: 11.5, color: palette.muted),
                      ),
                    ],
                  ),
                  if (kReceiptMenu) ...[
                    const SizedBox(width: 6),
                    // A fingertip, like the list's dot is now, and on the
                    // other side of the header from the way back.
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: InkWell(
                        onTap: _actions,
                        borderRadius: BorderRadius.circular(22),
                        child: Center(
                          child: Icon(Icons.more_vert_rounded,
                              size: 20, color: palette.ink),
                        ),
                      ),
                    ),
                  ],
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
                        if (_oversold.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: palette.hot,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text('بعت أكتر من الرصيد',
                                style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: palette.onHot)),
                          ),
                        ],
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
                        subtitle: 'كاش',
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
                      icon: const Icon(Icons.print_rounded, size: 18),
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
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _share,
                      icon: const Icon(Icons.ios_share_rounded, size: 18),
                      label: const Text('مشاركة'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(Sizes.ghostButton),
                        padding: EdgeInsets.zero,
                        side: BorderSide(color: palette.line),
                        foregroundColor: palette.ink,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Radii.button),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _shareImage,
                      icon: const Icon(Icons.image_rounded, size: 18),
                      label: const Text('صورة'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(Sizes.ghostButton),
                        padding: EdgeInsets.zero,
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
          // The 80 mm sheet, drawn off the side of the screen and taken with
          // toImage: the picture is the receipt itself, not a screenshot.
          Positioned(
            left: -400,
            top: 0,
            child: Material(
              color: Colors.white,
              child: RepaintBoundary(
                key: _sheetKey,
                child:
                    ReceiptSheet(ticket: ticket, pharmacy: _shop, phone: _phone),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
