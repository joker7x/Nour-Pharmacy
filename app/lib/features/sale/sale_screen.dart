import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/scan_lookup.dart';

import '../../data/invoice_guard.dart';
import '../../data/providers.dart';
import '../../data/arabic_counts.dart';
import '../../theme/tokens.dart';
import '../../widgets/barcode_sheet.dart';
import '../../widgets/common.dart';
import '../../widgets/states.dart';
import 'free_discount_sheet.dart';
import 'paid_dialog.dart';
import 'sale_controller.dart';

class SaleScreen extends ConsumerStatefulWidget {
  const SaleScreen({super.key, this.ticket});

  /// The ticket he is correcting, when he opened a saved one. Null on a new
  /// sale.
  final PosTicket? ticket;

  @override
  ConsumerState<SaleScreen> createState() => _SaleScreenState();
}

class _SaleScreenState extends ConsumerState<SaleScreen> {
  /// The last thing the scanner could not do, under the search box.
  String? _notice;

  final TextEditingController _search = TextEditingController();
  List<Item> _results = const [];

  /// What the customer handed over, when he chose to say. Null means he did
  /// not, and the sale is simply the total — nothing is required.
  Money? _paid;

  /// The way back after a delete: a strip of its own above the pay button, so
  /// nothing ever covers the button he pays with.
  String? _undoLabel;
  List<SaleLineDraft>? _undoLines;
  Timer? _undoTimer;

  @override
  void initState() {
    super.initState();
    // The background sync stops between pages while this is open: the counter
    // comes first, always.
    invoiceOpen.value = true;
    final ticket = widget.ticket;
    if (ticket != null) {
      ref.read(saleControllerProvider.notifier).edit(ticket);
    }
  }

  @override
  void dispose() {
    invoiceOpen.value = false;
    _undoTimer?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _offerUndo(String label, List<SaleLineDraft> lines) {
    _undoTimer?.cancel();
    setState(() {
      _undoLabel = label;
      _undoLines = lines;
    });
    _undoTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      setState(() {
        _undoLabel = null;
        _undoLines = null;
      });
    });
  }

  void _undo() {
    final lines = _undoLines;
    _undoTimer?.cancel();
    if (lines != null) {
      ref.read(saleControllerProvider.notifier).setLines(lines);
    }
    setState(() {
      _undoLabel = null;
      _undoLines = null;
    });
  }

  Future<void> _searchItems(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _results = const []);
      return;
    }
    final items = await ref.read(storeProvider).searchItems(query, limit: 6);
    if (!mounted) return;
    // A hidden item is off the shelf: it cannot be sold.
    setState(() => _results = items.where((item) => !item.hidden).toList());
  }

  /// Takes a line off with a five second way back: no dialog in the middle of
  /// a sale, and nothing lost by a wrong tap.
  void _delete(int index) {
    final controller = ref.read(saleControllerProvider.notifier);
    final before = [...ref.read(saleControllerProvider).lines];
    final line = before[index];
    controller.removeAt(index);
    _offerUndo('اتشال ${line.item.name}', before);
  }

  void _clearAll(SaleController controller) {
    final before = [...ref.read(saleControllerProvider).lines];
    controller.clear();
    _offerUndo('اتمسحت ${kItems.of(before.length)}', before);
  }

  /// Names the customer on this sale: one of the shop's own customers, or a
  /// name and a number typed on the spot.
  Future<void> _pickCustomer(SaleState state, SaleController controller) async {
    final palette = kPalette;
    final customers = await ref.read(storeProvider).customers();
    if (!mounted) return;
    final name = TextEditingController(text: state.customerName ?? '');
    final phone = TextEditingController(text: state.customerPhone ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setSheet) => AlertDialog(
          backgroundColor: palette.surface,
          title: Text('العميل',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: palette.ink)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                TextField(
                  controller: name,
                  textAlign: TextAlign.end,
                  decoration: const InputDecoration(hintText: 'الاسم'),
                ),
                TextField(
                  controller: phone,
                  textAlign: TextAlign.end,
                  keyboardType: TextInputType.phone,
                  decoration:
                      const InputDecoration(hintText: 'التليفون (اختياري)'),
                ),
                if (customers.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.end,
                    children: [
                      for (final customer in customers.take(12))
                        InkWell(
                          onTap: () => setSheet(() {
                            name.text = customer.name;
                            phone.text = customer.phone;
                          }),
                          borderRadius: BorderRadius.circular(Radii.pill),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(Radii.pill),
                              border: Border.all(color: palette.line),
                            ),
                            child: Text(customer.name,
                                style: TextStyle(
                                    fontSize: 12, color: palette.ink)),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text('بدون عميل',
                  style: TextStyle(fontSize: 14, color: palette.muted)),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text('حفظ',
                  style: TextStyle(fontSize: 14, color: palette.accent)),
            ),
          ],
        ),
      ),
    );
    if (!mounted) {
      name.dispose();
      phone.dispose();
      return;
    }
    if (saved == true) {
      controller.setCustomer(name: name.text, phone: phone.text);
    } else if (saved == false) {
      controller.setCustomer(name: '');
    }
    name.dispose();
    phone.dispose();
  }

  Future<void> _addByBarcode() async {
    final code = await scanBarcode(context);
    if (code == null || !mounted) return;
    final item = await itemForScan(ref.read(storeProvider), code);
    if (!mounted) return;
    if (item == null || item.hidden) {
      // Stays on the screen under the box he scanned into, with the code he
      // scanned, until the next scan or a tap. A bar at the bottom was gone
      // before he looked up from the scanner.
      // A different answer for a miss, so he knows without looking down.
      HapticFeedback.heavyImpact();
      setState(() => _notice = 'مفيش صنف بالباركود $code');
      return;
    }
    setState(() => _notice = null);
    // The scanner is in his hand and the item is behind it: the phone answers
    // before the line appears, so he is not waiting to know if it read.
    HapticFeedback.selectionClick();
    SystemSound.play(SystemSoundType.click);
    ref.read(saleControllerProvider.notifier).scan(item);
  }

  /// Asks for the amount off the whole invoice and puts it on the cart.
  Future<void> _askInvoiceDiscount(Money total) async {
    final amount = await showModalBottomSheet<Money>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FreeDiscountSheet(total: total),
    );
    if (amount == null || !mounted) return;
    ref.read(saleControllerProvider.notifier).setInvoiceDiscount(amount);
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final state = ref.watch(saleControllerProvider);
    final controller = ref.read(saleControllerProvider.notifier);
    final quote = state.quote;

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
                    icon: const Icon(Icons.arrow_forward_ios_rounded, size: 18),
                    color: palette.ink,
                  ),
                  PopupMenuButton<int>(
                    icon: Icon(Icons.more_vert_rounded, size: 20, color: palette.ink),
                    onSelected: (_) => _clearAll(controller),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 0, child: Text('مسح الكل')),
                    ],
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                          state.editingNumber == null
                              ? 'بيع جديد'
                              : 'تعديل فاتورة رقم ${state.editingNumber}',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: palette.ink,
                            letterSpacing: -0.6,
                          )),
                      Text(
                        quote.isEmpty
                            ? 'فاتورة جديدة'
                            : kItems.of(quote.itemCount),
                        style: TextStyle(fontSize: 12, color: palette.muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_notice != null)
              ErrorCard(
                message: _notice!,
                onRetry: () => setState(() => _notice = null),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onChanged: _searchItems,
                // One field does both: typing finds the item, and the scanner
                // is the same box's other half. The big blue button that used
                // to sit beside it was a second primary action on a screen
                // that only needs one.
                decoration: InputDecoration(
                  hintText: 'ابحث بالاسم أو الباركود',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: IconButton(
                    tooltip: 'سكان الباركود',
                    onPressed: _addByBarcode,
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 22),
                  ),
                ),
              ),
            ),
            // The customer, when he names one: a sale to a name is still
            // that name's when he looks it up later.
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Row(
                children: [
                  const Spacer(),
                  InkWell(
                    onTap: () => _pickCustomer(state, controller),
                    borderRadius: BorderRadius.circular(Radii.pill),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: state.customerName == null
                            ? palette.surface
                            : palette.tint,
                        borderRadius: BorderRadius.circular(Radii.pill),
                        border: Border.all(
                            color: state.customerName == null
                                ? palette.line
                                : palette.accent),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.person_rounded,
                              size: 14,
                              color: state.customerName == null
                                  ? palette.muted
                                  : palette.accent),
                          const SizedBox(width: 4),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 220),
                            child: Text(
                              state.customerName ?? 'العميل',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: state.customerName == null
                                      ? palette.muted
                                      : palette.accent),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_results.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Panel(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      for (final item in _results)
                        // The panel paints its own colour, so the tile needs a
                        // Material of its own or the tap splash never shows.
                        Material(
                          type: MaterialType.transparency,
                          child: ListTile(
                            dense: true,
                            title: Text(item.name,
                                style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: palette.ink)),
                            subtitle: Text(
                              '${item.itemCode} · ${item.salesPrice.grouped} · '
                              '${kBoxes.of(item.stockPacks)}',
                              style:
                                  TextStyle(fontSize: 12, color: palette.muted),
                            ),
                            trailing:
                                Icon(Icons.add_circle_rounded, color: palette.accent),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              controller.scan(item);
                              _search.clear();
                              setState(() => _results = const []);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: quote.isEmpty
                  ? Center(
                      child: Text(
                        'ابدأ بسكان الباركود أو ابحث عن الصنف',
                        style: TextStyle(fontSize: 14, color: palette.muted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: quote.lines.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => _CartLine(
                        line: quote.lines[index],
                        draft: state.lines[index],
                        index: index,
                        onDelete: () => _delete(index),
                      ),
                    ),
            ),
            if (_undoLabel != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: palette.ink,
                    borderRadius: BorderRadius.circular(Radii.card),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(_undoLabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 13, color: Colors.white)),
                      ),
                      TextButton(
                        onPressed: _undo,
                        child: Text('رجّعه',
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Colors.white)),
                      ),
                    ],
                  ),
                ),
              ),
            if (!quote.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Column(
                  children: [
                    Panel(
                      child: Column(
                        children: [
                          _TotalRow(label: 'الإجمالي', money: quote.subtotal),
                          if (kFreeDiscount) ...[
                            const SizedBox(height: 6),
                            InkWell(
                              onTap: () =>
                                  _askInvoiceDiscount(quote.grandTotal),
                              child: _TotalRow(
                                label: 'خصم على الفاتورة',
                                money: state.invoiceDiscount.isZero
                                    ? null
                                    : state.invoiceDiscount,
                                hint: 'ضيف',
                                color: palette.danger,
                                negative: !state.invoiceDiscount.isZero,
                              ),
                            ),
                          ],
                          // Only the line discounts get a second row. The
                          // invoice discount is already the row above; showing
                          // the same pounds twice reads as twice the discount.
                          if (!quote.discount.isZero) ...[
                            const SizedBox(height: 6),
                            _TotalRow(
                              label: 'الخصم',
                              money: quote.discount,
                              color: palette.danger,
                              negative: true,
                            ),
                          ],
                          const Divider(height: 18),
                          Row(
                            children: [
                              Text('المطلوب',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: palette.ink)),
                              const Spacer(),
                              MoneyText(state.grandTotal, size: 22, unit: true),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (state.error != null) ...[
                      const SizedBox(height: 8),
                      // The failure stays on the screen with its own words,
                      // not a four-second bar he can miss while a customer is
                      // waiting.
                      ErrorCard(
                        message: state.error!,
                        onRetry: state.saving
                            ? null
                            : () => ref
                                .read(saleControllerProvider.notifier)
                                .save(
                                  shiftId: ref.read(shiftIdProvider),
                                  cashier: 'محمد',
                                  paid: _paid ?? state.grandTotal,
                                ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    // One small button, and the phone's own keyboard behind
                    // it. He types what was handed over only if he wants to;
                    // the sale never waits for it.
                    Row(
                      children: [
                        OutlinedButton(
                          onPressed: state.saving
                              ? null
                              : () async {
                                  final typed = await showPaidDialog(context,
                                      total: state.grandTotal, current: _paid);
                                  if (!context.mounted || typed == null) return;
                                  setState(() => _paid = typed);
                                },
                          style: OutlinedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            side: BorderSide(color: palette.line),
                          ),
                          child: Text(
                            _paid == null
                                ? 'المدفوع'
                                : 'المدفوع ${_paid!.grouped}',
                            style:
                                TextStyle(fontSize: 12.5, color: palette.muted),
                          ),
                        ),
                        if (_paid != null && _paid! > state.grandTotal) ...[
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                                'الباقي ${(_paid! - state.grandTotal).grouped}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: palette.accent)),
                          ),
                        ],
                        const Spacer(),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: state.saving
                          ? null
                          : () async {
                              final ticket = await ref
                                  .read(saleControllerProvider.notifier)
                                  .save(
                                    shiftId: ref.read(shiftIdProvider),
                                    cashier: 'محمد',
                                    paid: _paid ?? state.grandTotal,
                                  );
                              if (ticket == null || !context.mounted) return;
                              setState(() => _paid = null);
                              context.go('/receipt', extra: ticket);
                            },
                      child: state.saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          // The label and the total on one line, and neither
                          // allowed to push the other off the button: a big
                          // cart can carry a big number, and the button is
                          // the one thing on this screen that must never be
                          // cut.
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Flexible(
                                  child: Text('حفظ الفاتورة · ',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                ),
                                Flexible(
                                  child: Text(state.grandTotal.grouped,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                ),
                              ],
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

class _CartLine extends ConsumerStatefulWidget {
  const _CartLine({
    required this.line,
    required this.draft,
    required this.index,
    required this.onDelete,
  });

  final SaleLine line;
  final SaleLineDraft draft;
  final int index;
  final VoidCallback onDelete;

  @override
  ConsumerState<_CartLine> createState() => _CartLineState();
}

class _CartLineState extends ConsumerState<_CartLine> {
  /// The count of the unit the line is on, typed straight into his keypad
  /// instead of a picker.
  /// Kept until the line goes away: the dialog is still drawing itself as it
  /// closes, so a controller disposed the moment it pops is a dead controller
  /// under a live field.
  final List<TextEditingController> _fields = [];

  @override
  void dispose() {
    for (final field in _fields) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _typeQuantity(BuildContext context, int current) async {
    final field = TextEditingController(text: '$current');
    _fields.add(field);
    final value = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kPalette.surface,
        title: Text('العدد',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: kPalette.ink)),
        content: TextField(
          controller: field,
          autofocus: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 24, fontWeight: FontWeight.w700, color: kPalette.ink),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('رجوع',
                style: TextStyle(fontSize: 14, color: kPalette.ink)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext)
                .pop(int.tryParse(field.text.trim())),
            child: Text('تم',
                style: TextStyle(fontSize: 14, color: kPalette.accent)),
          ),
        ],
      ),
    );
    if (value != null) {
      ref
          .read(saleControllerProvider.notifier)
          .setQuantity(widget.index, value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final controller = ref.read(saleControllerProvider.notifier);
    final line = widget.line;
    final draft = widget.draft;
    final unit = controller.unitOf(draft);
    final quantity = controller.quantityOf(draft);
    final divisible = draft.item.isDivisible;

    return Dismissible(
      key: ValueKey('sale-line-${draft.item.id}'),
      direction: DismissDirection.horizontal,
      background: Container(
        // The line slides away to the left, so the word sits on the right,
        // where the gap opens.
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: palette.danger,
          borderRadius: BorderRadius.circular(Radii.card),
        ),
        child: Text('حذف',
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Colors.white)),
      ),
      onDismissed: (_) => widget.onDelete(),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                // The way off the invoice sits at the far edge, nowhere near
                // the money, and it is a bin rather than an x so it cannot be
                // read as a multiplication sign.
                InkWell(
                  onTap: widget.onDelete,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(Icons.delete_rounded,
                        size: 20, color: palette.muted),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(line.name,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: palette.ink)),
                      const SizedBox(height: 2),
                      Text(
                        '${unit.singular} '
                        '${(unit == SaleUnit.pack ? line.salesPrice : line.unitPrice).grouped}',
                        style: TextStyle(fontSize: 12, color: palette.muted),
                      ),
                    ],
                  ),
                ),
                MoneyText(line.lineTotal, size: 17),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                // One tap flips the whole line between شريط and علبة, and the
                // price and the stock follow the unit.
                if (divisible)
                  InkWell(
                    onTap: () => controller.setUnit(widget.index,
                        unit == SaleUnit.pack ? SaleUnit.strip : SaleUnit.pack),
                    borderRadius: BorderRadius.circular(Radii.pill),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: palette.tint,
                        borderRadius: BorderRadius.circular(Radii.pill),
                        border: Border.all(color: palette.accent),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(unit.singular,
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: palette.accent)),
                        ],
                      ),
                    ),
                  ),
                const Spacer(),
                _StepButton(
                  icon: Icons.remove_rounded,
                  onTap: () => controller.bump(widget.index, -1),
                ),
                InkWell(
                  onTap: () => _typeQuantity(context, quantity),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 58,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    alignment: Alignment.center,
                    child: Text('$quantity',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: palette.ink,
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ])),
                  ),
                ),
                _StepButton(
                  icon: Icons.add_rounded,
                  onTap: () => controller.bump(widget.index, 1),
                ),
                const SizedBox(width: 6),
                PopupMenuButton<int>(
                  onSelected: (value) =>
                      controller.setDiscount(widget.index, value),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 0, child: Text('بدون خصم')),
                    PopupMenuItem(value: 500, child: Text('خصم 5%')),
                    PopupMenuItem(value: 1000, child: Text('خصم 10%')),
                    PopupMenuItem(value: 1500, child: Text('خصم 15%')),
                    PopupMenuItem(value: 2000, child: Text('خصم 20%')),
                  ],
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: line.discount.isZero ? palette.tint : palette.hot,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      line.discount.isZero
                          ? 'خصم'
                          : 'خصم ${line.discountPercent.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: line.discount.isZero
                            ? palette.muted
                            : palette.onHot,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (overShelf(draft))
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('بعت أكتر من الرصيد',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: palette.danger)),
              ),
          ],
        ),
      ),
    );
  }
}

/// True when the line asks for more than the shelf holds. The sale is not
/// blocked: he sells what the customer asks for and the balance goes under
/// zero, so the line says so instead of stopping him.
bool overShelf(SaleLineDraft draft) {
  final onShelf = draft.item.stripsOnHand;
  final asked = draft.packs * draft.item.parts + draft.units;
  return asked > onShelf;
}

/// One of the two round buttons either side of the count.
class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: kPalette.tint,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(icon, size: 18, color: kPalette.ink),
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    this.money,
    this.hint,
    this.color,
    this.negative = false,
  });

  final String label;
  final Money? money;

  /// What to say in place of the amount when there is none yet.
  final String? hint;
  final Color? color;
  final bool negative;

  @override
  Widget build(BuildContext context) {
    final amount = money;
    return Row(
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: kPalette.muted)),
        const Spacer(),
        if (amount == null)
          Text(hint ?? '—',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: kPalette.accent))
        else
          MoneyText(
            negative ? amount : amount,
            size: 15,
            color: color,
          ),
      ],
    );
  }
}
