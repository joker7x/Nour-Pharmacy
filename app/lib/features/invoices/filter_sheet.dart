import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/invoice_filter.dart';
import '../../theme/tokens.dart';

/// The filter he opens over a list of invoices: a period, a number or an item,
/// a state, and — on the supplier side — which supplier.
///
/// It returns the filter to use, or null when he backs out.
Future<InvoiceFilter?> showInvoiceFilter(
  BuildContext context, {
  required InvoiceFilter filter,
  bool purchases = false,
  List<Vendor> vendors = const [],
}) {
  return showModalBottomSheet<InvoiceFilter>(
    context: context,
    isScrollControlled: true,
    backgroundColor: kPalette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (sheetContext) => _FilterSheet(
      filter: filter,
      purchases: purchases,
      vendors: vendors,
    ),
  );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.filter,
    required this.purchases,
    required this.vendors,
  });

  final InvoiceFilter filter;
  final bool purchases;
  final List<Vendor> vendors;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late InvoiceFilter _draft = widget.filter;
  late final TextEditingController _query =
      TextEditingController(text: widget.filter.query);
  late final TextEditingController _from = TextEditingController(
      text: widget.filter.from == null ? '' : dmy(widget.filter.from!));
  late final TextEditingController _to = TextEditingController(
      text: widget.filter.to == null ? '' : dmy(widget.filter.to!));

  @override
  void dispose() {
    _query.dispose();
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          18, 16, 18, MediaQuery.of(context).viewInsets.bottom + 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('فلتر الفواتير',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                  const SizedBox(height: 14),
                  _label('المدة'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _chip('الكل', InvoicePeriod.all),
                      _chip('النهاردة', InvoicePeriod.today),
                      _chip('آخر ٧ أيام', InvoicePeriod.week),
                      _chip('آخر ٣٠ يوم', InvoicePeriod.month),
                      _chip('الشهر ده', InvoicePeriod.thisMonth),
                      _chip('من - إلى', InvoicePeriod.custom),
                    ],
                  ),
                  if (_draft.period == InvoicePeriod.custom) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _dayField('من', _from)),
                        const SizedBox(width: 10),
                        Expanded(child: _dayField('إلى', _to)),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'سيبها فاضية تبقى كل الفترات — مش فاضية يعني مفيش فواتير',
                        textAlign: TextAlign.end,
                        style: TextStyle(
                            fontSize: 11, color: palette.muted, height: 1.4),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  _label('رقم الفاتورة أو الصنف'),
                  TextField(
                    controller: _query,
                    style: TextStyle(fontSize: 14, color: palette.ink),
                    decoration: const InputDecoration(
                      isDense: true,
                      hintText: 'اكتب رقم الفاتورة أو اسم الصنف',
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _label('الحالة'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: widget.purchases
                        ? [
                            _status('الكل', null),
                            _status('مستلمة', 'received'),
                            _status('مرتجعة', 'returned'),
                          ]
                        : [
                            _status('الكل', null),
                            _status('مكتملة', 'completed'),
                            _status('مرتجعة', 'returned'),
                          ],
                  ),
                  if (widget.purchases) ...[
                    const SizedBox(height: 14),
                    _label('المورد'),
                    InkWell(
                      onTap: _pickVendor,
                      borderRadius: BorderRadius.circular(Radii.field),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: palette.line),
                          borderRadius: BorderRadius.circular(Radii.field),
                        ),
                        child: Row(
                          children: [
                            Text(_draft.vendorName ?? 'كل الموردين',
                                style: TextStyle(
                                    fontSize: 13.5, color: palette.ink)),
                            const Spacer(),
                            Icon(Icons.expand_more_rounded,
                                size: 18, color: palette.muted),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              TextButton(
                onPressed: () =>
                    Navigator.of(context).pop(const InvoiceFilter()),
                child:
                    Text('مسح الفلتر', style: TextStyle(color: palette.onHot)),
              ),
              const Spacer(),
              FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size(96, Sizes.button)),
                onPressed: () => Navigator.of(context).pop(_draft.copyWith(
                    query: _query.text,
                    from: parseDay(_from.text),
                    to: parseDay(_to.text))),
                child: const Text('تم'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: TextStyle(fontSize: 11.5, color: kPalette.muted)),
      );

  Widget _chip(String label, InvoicePeriod period) {
    final on = _draft.period == period;
    return InkWell(
      onTap: () => setState(() => _draft = _draft.copyWith(period: period)),
      borderRadius: BorderRadius.circular(Radii.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: on ? kPalette.tint : kPalette.surface,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(color: on ? kPalette.accent : kPalette.line),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                color: on ? kPalette.accent : kPalette.ink)),
      ),
    );
  }

  Widget _status(String label, String? status) {
    final on = _draft.status == status;
    return InkWell(
      onTap: () => setState(() => _draft = status == null
          ? _draft.copyWith(clearStatus: true)
          : _draft.copyWith(status: status)),
      borderRadius: BorderRadius.circular(Radii.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: on ? kPalette.tint : kPalette.surface,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(color: on ? kPalette.accent : kPalette.line),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                color: on ? kPalette.accent : kPalette.ink)),
      ),
    );
  }

  /// A day he can type the way he says it (dd/mm/yyyy, the slashes coming in
  /// by themselves) or pick off a calendar, whichever he reaches for.
  Widget _dayField(String label, TextEditingController controller) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: kPalette.muted)),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.datetime,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: kPalette.ink),
                  inputFormatters: [
                    TextInputFormatter.withFunction((oldValue, newValue) =>
                        oldValue.copyWith(
                            text: maskDay(newValue.text),
                            selection: TextSelection.collapsed(
                                offset: maskDay(newValue.text).length))),
                  ],
                  decoration: const InputDecoration(
                    isDense: true,
                    hintText: 'dd/mm/yyyy',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: () => _pickDay(controller),
                borderRadius: BorderRadius.circular(Radii.field),
                child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    border: Border.all(color: kPalette.line),
                    borderRadius: BorderRadius.circular(Radii.field),
                  ),
                  child: Icon(Icons.calendar_month_rounded,
                      size: 18, color: kPalette.muted),
                ),
              ),
            ],
          ),
        ],
      );

  Future<void> _pickDay(TextEditingController controller) async {
    final now = DateTime.now();
    final current = parseDay(controller.text) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1, 12, 31),
      locale: const Locale('ar', 'EG'),
    );
    if (picked == null) return;
    setState(() => controller.text = dmy(picked));
  }

  Future<void> _pickVendor() async {
    final picked = await showModalBottomSheet<Vendor>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => _VendorPicker(vendors: widget.vendors),
    );
    if (picked == null || !mounted) return;
    setState(() =>
        _draft = _draft.copyWith(vendorId: picked.id, vendorName: picked.name));
  }
}

/// The 584 suppliers, searchable by name.
class _VendorPicker extends StatefulWidget {
  const _VendorPicker({required this.vendors});

  final List<Vendor> vendors;

  @override
  State<_VendorPicker> createState() => _VendorPickerState();
}

class _VendorPickerState extends State<_VendorPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final rows = widget.vendors
        .where((v) => _query.trim().isEmpty || v.name.contains(_query.trim()))
        .toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 14, 16, MediaQuery.of(context).viewInsets.bottom + 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(fontSize: 14, color: kPalette.ink),
            decoration: const InputDecoration(
              isDense: true,
              hintText: 'ابحث باسم المورد',
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            ),
          ),
          const SizedBox(height: 10),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: rows.length,
              itemBuilder: (context, i) => ListTile(
                dense: true,
                title: Text(rows[i].name,
                    style: TextStyle(fontSize: 13.5, color: kPalette.ink)),
                onTap: () => Navigator.of(context).pop(rows[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
