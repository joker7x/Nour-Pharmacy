import 'package:flutter/material.dart';

import '../../data/label_template.dart';
import '../../theme/tokens.dart';

/// What he can put on the sticker beside what is already there.
enum AddFieldChoice { date, price, itemName, pharmacy, batch, freeText }

/// The «أضف حقل» list: a date, the price, the item's name, the pharmacy's
/// name, the batch number, or a line he types himself.
///
/// Its own widget so it can be rendered and checked without the printer, the
/// picture or a phone.
class AddFieldSheet extends StatelessWidget {
  const AddFieldSheet({super.key, this.itemExpiry = ''});

  /// The item's own expiry, offered as the date when there is one.
  final String itemExpiry;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final rows = <(AddFieldChoice, IconData, String, String)>[
      (
        AddFieldChoice.date,
        Icons.event_rounded,
        'تاريخ',
        itemExpiry.isEmpty
            ? 'تكتبه بنفسك'
            : 'من الصنف ($itemExpiry) أو تكتبه بنفسك',
      ),
      (AddFieldChoice.price, Icons.sell_rounded, 'السعر', 'سعر الصنف'),
      (
        AddFieldChoice.itemName,
        Icons.inventory_2_rounded,
        'اسم الصنف',
        'نسخة تانية من الاسم في مكان تاني',
      ),
      (
        AddFieldChoice.pharmacy,
        Icons.storefront_rounded,
        'اسم الصيدلية',
        'نسخة تانية من اسم الصيدلية',
      ),
      (
        AddFieldChoice.batch,
        Icons.confirmation_number_rounded,
        'رقم التشغيلة',
        'رقم التشغيلة اللي في الفاتورة',
      ),
      (
        AddFieldChoice.freeText,
        Icons.text_fields_rounded,
        'سطر حر',
        'أي كلمة تكتبها',
      ),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('أضف حقل على الليبل',
              textAlign: TextAlign.end,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: palette.ink)),
          const SizedBox(height: 4),
          Text('الحقل بينزل على الليبل وبعدها تحرّكه بإيدك لأي مكان.',
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 12, color: palette.muted)),
          const SizedBox(height: 10),
          for (final row in rows)
            InkWell(
              onTap: () => Navigator.of(context).pop(row.$1),
              borderRadius: BorderRadius.circular(Radii.field),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                child: Row(
                  children: [
                    Icon(row.$2, size: 20, color: palette.accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(row.$3,
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: palette.ink)),
                          Text(row.$4,
                              style: TextStyle(
                                  fontSize: 11.5, color: palette.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The field a choice turns into, at a place on the sticker that is free
/// enough to grab. He drags it from there.
LabelField fieldForChoice(AddFieldChoice choice,
    {String text = '', required int x, required int y}) {
  return switch (choice) {
    AddFieldChoice.date =>
      LabelField(kind: LabelFieldKind.freeText, text: text, x: x, y: y),
    AddFieldChoice.price => LabelField(kind: LabelFieldKind.price, x: x, y: y),
    AddFieldChoice.itemName =>
      LabelField(kind: LabelFieldKind.itemName, x: x, y: y),
    AddFieldChoice.pharmacy =>
      LabelField(kind: LabelFieldKind.pharmacy, x: x, y: y),
    AddFieldChoice.batch => LabelField(kind: LabelFieldKind.batch, x: x, y: y),
    AddFieldChoice.freeText =>
      LabelField(kind: LabelFieldKind.freeText, text: text, x: x, y: y),
  };
}
