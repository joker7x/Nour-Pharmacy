import 'package:flutter/material.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/expiry_text.dart';
import '../../theme/tokens.dart';
import 'purchase_controller.dart';

/// The sheet behind one supplier line: the public price and the expiry, and
/// the two numbers they add up to. It is its own widget so it can be laid out
/// and photographed at the phone's size, away from the invoice behind it.
class PurchaseLineSheet extends StatefulWidget {
  const PurchaseLineSheet({
    super.key,
    required this.input,
    required this.onSave,
    required this.onRemove,
  });

  final PurchaseLineInput input;

  /// The price he typed, the expiry as the store keeps it, and the line's own
  /// discount. An empty expiry means the catalog's own date governs the line;
  /// a null discount means the line has none.
  final void Function(Money? publicPrice, String expiry, LineDiscount? discount)
      onSave;
  final VoidCallback onRemove;

  @override
  State<PurchaseLineSheet> createState() => _PurchaseLineSheetState();
}

class _PurchaseLineSheetState extends State<PurchaseLineSheet> {
  late final TextEditingController _public;
  late final TextEditingController _expiry;
  late final TextEditingController _discount;

  /// True while the expiry in the field is the catalog's own, untouched.
  late bool _fromCatalog;

  /// The field's own formatter, seeded with whatever the field starts with, so
  /// the catalog's month is not lost on his first keystroke.
  late final ExpiryInputFormatter _formatter;

  /// While the field still holds the catalog's own date it is selected the
  /// moment he taps it, so his first digit replaces the date instead of being
  /// added to the end of it.
  final FocusNode _expiryFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    final input = widget.input;
    _public = TextEditingController(
        text: (input.publicPrice ?? input.item.salesPrice).plain);
    // The catalog's own expiry is filled in already: on most lines he types
    // nothing at all, and the field says where the date came from.
    _expiry = TextEditingController(
        text: expiryLabel(input.expiryDate.isEmpty
            ? input.item.expiryDate
            : input.expiryDate));
    // The supplier's percent, typed where the boxes are typed: this is the
    // number he reads off the paper and the one that decides what he pays.
    final current = input.discount;
    _discount = TextEditingController(
        text: current == null || !current.isPercent ? '' : current.plain);
    _fromCatalog =
        input.expiryDate.isEmpty && input.item.expiryDate.isNotEmpty;
    _formatter = ExpiryInputFormatter(initial: _expiry.text);
    _expiryFocus.addListener(() {
      if (!_expiryFocus.hasFocus) {
        // A year of two digits becomes 20YY once he leaves the field: 9/27 is
        // September 2027.
        final done = _formatter.complete();
        if (done != _expiry.text) _expiry.text = done;
        return;
      }
      if (!_fromCatalog) return;
      _expiry.selection = TextSelection(
          baseOffset: 0, extentOffset: _expiry.text.length);
    });
  }

  @override
  void dispose() {
    _public.dispose();
    _expiry.dispose();
    _discount.dispose();
    _expiryFocus.dispose();
    super.dispose();
  }

  /// What the box costs him is the public price less the line's own percent:
  /// it is never typed, and it never moves when the quantity does.
  /// What he typed in the discount field, as a percent off the box. Empty is
  /// no discount; anything that does not parse is ignored rather than guessed.
  LineDiscount? get _typedDiscount {
    final text = _discount.text.trim().replaceAll('%', '').replaceAll(',', '.');
    if (text.isEmpty) return null;
    final amount = Money.tryParse(text);
    if (amount == null || amount.piasters <= 0) return null;
    return LineDiscount(cents: amount.piasters, isPercent: true);
  }

  PurchaseLine _preview() {
    final input = widget.input;
    final typedPublic = Money.tryParse(_public.text) ??
        input.publicPrice ??
        input.item.salesPrice;
    return PurchaseLine.price(
      id: 'preview-${input.item.id}',
      item: input.item,
      packs: input.packs < 1 ? 1 : input.packs,
      bonus: input.bonus,
      salesPrice: typedPublic,
      costPrice: typedPublic,
      discount: _typedDiscount,
      expiryDate: input.expiryDate.isEmpty ? null : input.expiryDate,
    );
  }

  @override
  Widget build(BuildContext context) {
    final input = widget.input;
    final preview = _preview();
    final packs = input.packs < 1 ? 1 : input.packs;
    final perBox = Money(preview.lineTotal.piasters ~/ packs);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          18, 16, 18, MediaQuery.of(context).viewInsets.bottom + 20),
      // The two buttons stay pinned at the foot of the sheet; only the fields
      // above them scroll on a screen too short to hold them.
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
                  Text(input.item.name,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: kPalette.ink)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: _field('سعر الجمهور', _public)),
                      const SizedBox(width: 10),
                      Expanded(child: _field('خصم %', _discount)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _expiryField(),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: kPalette.tint,
                      borderRadius: BorderRadius.circular(Radii.field),
                    ),
                    child: Row(
                      children: [
                        Text('سعر الصيدلي ${perBox.grouped}',
                            style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: kPalette.ink)),
                        const Spacer(),
                        Text('إجمالي السطر ${preview.lineTotal.grouped}',
                            style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: kPalette.ink)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              TextButton(
                onPressed: () {
                  widget.onRemove();
                  Navigator.of(context).pop();
                },
                child: Text('مسح الصنف',
                    style: TextStyle(color: kPalette.onHot)),
              ),
              const Spacer(),
              // The theme makes a filled button as wide as the screen, which
              // a button sitting in a row cannot be: this one is given its own
              // width so it lays out inside the sheet.
              FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size(96, Sizes.button)),
                onPressed: () {
                  // An untouched field leaves the line on the catalog's own
                  // date; only a date he typed is written on the line.
                  widget.onSave(
                      Money.tryParse(_public.text),
                      _fromCatalog
                          ? ''
                          : (parseExpiry(_expiry.text) ?? ''),
                      _typedDiscount);
                  Navigator.of(context).pop();
                },
                child: const Text('تم'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The expiry field: the catalog's date already in it, «من الكتالوج» beside
  /// the label while it is untouched, and the calendar behind the field for the
  /// times typing is not what he wants.
  Widget _expiryField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('الصلاحية',
                style: TextStyle(fontSize: 11.5, color: kPalette.muted)),
            if (_fromCatalog) ...[
              const SizedBox(width: 6),
              Text('من الكتالوج',
                  style: TextStyle(fontSize: 10.5, color: kPalette.accent)),
            ],
          ],
        ),
        const SizedBox(height: 4),
        TextField(
          controller: _expiry,
          focusNode: _expiryFocus,
          keyboardType: TextInputType.number,
          inputFormatters: [_formatter],
          style: TextStyle(fontSize: 14, color: kPalette.ink),
          onChanged: (_) {
            if (_fromCatalog) setState(() => _fromCatalog = false);
          },
          decoration: const InputDecoration(
            isDense: true,
            hintText: 'MM/YYYY',
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _field(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: TextStyle(fontSize: 11.5, color: kPalette.muted)),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          style: TextStyle(fontSize: 14, color: kPalette.ink),
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          ),
        ),
      ],
    );
  }
}
