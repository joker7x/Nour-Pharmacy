import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../data/arabic_counts.dart';
import '../../theme/tokens.dart';

/// The one write the expiry and dead-stock screens carry: take a percent off
/// the public price of a set of items, in one go, after showing exactly what
/// it does to them.
Future<void> showDiscountSheet(
  BuildContext context,
  WidgetRef ref, {
  required List<Item> items,
  required String title,
}) async {
  var percent = 10;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: kPalette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: kPalette.ink)),
            const SizedBox(height: 4),
            Text('${kItems.of(items.length)} · الخصم على سعر الجمهور',
                style: TextStyle(fontSize: 12, color: kPalette.muted)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [
                for (final value in const [5, 10, 15, 20])
                  ChoiceChip(
                    label: Text('$value%'),
                    selected: percent == value,
                    onSelected: (_) => setSheetState(() => percent = value),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              constraints: const BoxConstraints(maxHeight: 220),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final item in items.take(8))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 13, color: kPalette.ink)),
                          ),
                          Text(item.salesPrice.grouped,
                              style: TextStyle(
                                  fontSize: 12, color: kPalette.muted)),
                          const SizedBox(width: 8),
                          Text(
                            (item.salesPrice -
                                    item.salesPrice.percent(percent * 100))
                                .grouped,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: kPalette.accent),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 50,
              child: FilledButton(
                onPressed: () async {
                  final store = ref.read(storeProvider);
                  for (final item in items) {
                    // The row as it is now: the shelf may have moved while
                    // this sheet was open, and a discount is not a reason to
                    // put it back.
                    final fresh = await store.itemById(item.id) ?? item;
                    final next = fresh.copyWith(
                      salesPrice: fresh.salesPrice -
                          fresh.salesPrice.percent(percent * 100),
                      rev: fresh.rev + 1,
                    );
                    await store.upsertItem(next);
                  }
                  if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                },
                child: Text('خصم $percent% على ${kItems.of(items.length)}'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
