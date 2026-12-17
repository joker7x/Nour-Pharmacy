import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/barcode_sheet.dart';
import '../../widgets/common.dart';
import 'purchase_controller.dart';

class PurchaseScreen extends ConsumerStatefulWidget {
  const PurchaseScreen({super.key});

  @override
  ConsumerState<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends ConsumerState<PurchaseScreen> {
  final TextEditingController _search = TextEditingController();
  final TextEditingController _code = TextEditingController();
  List<Item> _results = const [];
  List<Vendor> _vendors = const [];

  @override
  void initState() {
    super.initState();
    _loadVendors();
  }

  Future<void> _loadVendors() async {
    final vendors = await ref.read(storeProvider).vendors();
    if (!mounted) return;
    setState(() => _vendors = vendors);
    if (vendors.isNotEmpty &&
        ref.read(purchaseControllerProvider).vendor == null) {
      ref.read(purchaseControllerProvider.notifier).setVendor(vendors.first);
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _searchItems(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _results = const []);
      return;
    }
    final items = await ref.read(storeProvider).searchItems(query, limit: 6);
    if (!mounted) return;
    setState(() => _results = items);
  }

  Future<void> _addByBarcode() async {
    final code = await scanBarcode(context);
    if (code == null || !mounted) return;
    final item = await ref.read(storeProvider).itemByCode(code);
    if (!mounted) return;
    if (item == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('مفيش صنف بالباركود $code')),
      );
      return;
    }
    ref.read(purchaseControllerProvider.notifier).addItem(item);
  }

  Future<void> _save() async {
    final invoice = await ref.read(purchaseControllerProvider.notifier).save();
    if (invoice == null || !mounted) return;
    final below = ref.read(purchaseControllerProvider).belowMinimum;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(below
            ? 'تم حفظ الفاتورة ${invoice.grandTotal.grouped} — أقل من الحد الأدنى'
            : 'تم حفظ الفاتورة ${invoice.grandTotal.grouped}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final state = ref.watch(purchaseControllerProvider);
    final controller = ref.read(purchaseControllerProvider.notifier);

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
                    icon: const Icon(Icons.arrow_forward_ios, size: 18),
                    color: palette.ink,
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('فاتورة مورد',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: palette.ink,
                            letterSpacing: -0.6,
                          )),
                      Text(
                        '${state.lines.length} أصناف · ${state.boxes} علبة',
                        style: TextStyle(fontSize: 12, color: palette.muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  Panel(
                    child: Column(
                      children: [
                        if (_vendors.isNotEmpty)
                          DropdownButtonFormField<Vendor>(
                            initialValue: state.vendor,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'المورد',
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                            ),
                            items: [
                              for (final vendor in _vendors)
                                DropdownMenuItem(
                                  value: vendor,
                                  child: Text(
                                    vendor.name,
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: palette.ink),
                                  ),
                                ),
                            ],
                            onChanged: (vendor) {
                              if (vendor != null) controller.setVendor(vendor);
                            },
                          ),
                        Divider(color: palette.line, height: 1),
                        TextField(
                          controller: _code,
                          onChanged: controller.setInvoiceCode,
                          decoration: const InputDecoration(
                            hintText: 'رقم فاتورة المورد',
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _search,
                          onChanged: _searchItems,
                          decoration: const InputDecoration(
                            hintText: 'أضف صنف بالاسم أو الباركود',
                            prefixIcon: Icon(Icons.search, size: 20),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          onPressed: _addByBarcode,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(96, 52),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.qr_code_scanner, size: 20),
                              SizedBox(width: 6),
                              Text('سكان'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_results.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Panel(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          children: [
                            for (final item in _results)
                              ListTile(
                                dense: true,
                                title: Text(item.name,
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: palette.ink)),
                                subtitle: Text(
                                  '${item.itemCode} · الجمهور '
                                  '${item.salesPrice.grouped} · الصيدلي '
                                  '${item.costPrice.grouped}',
                                  style: TextStyle(
                                      fontSize: 12, color: palette.muted),
                                ),
                                trailing:
                                    Icon(Icons.add_circle, color: palette.accent),
                                onTap: () {
                                  controller.addItem(item);
                                  _search.clear();
                                  setState(() => _results = const []);
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  for (var index = 0; index < state.lines.length; index++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _PurchaseLineTile(
                        key: ValueKey(state.lines[index].item.id),
                        input: state.lines[index],
                        index: index,
                      ),
                    ),
                  if (state.lines.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Panel(
                      tonal: true,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Text('إجمالي الفاتورة',
                                  style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: palette.ink)),
                              const Spacer(),
                              MoneyText(state.total, size: 20),
                            ],
                          ),
                          const Divider(height: 18),
                          _kv('عدد العلب', '${state.boxes}'),
                          _kv('إجمالي سعر الجمهور', state.publicTotal.grouped),
                          if (state.vendor != null)
                            _kv('الحد الأدنى',
                                state.vendor!.minimumOrder.grouped),
                          if (state.vendor != null &&
                              !state.vendor!.minimumOrder.isZero)
                            _kv(
                              'الفرق عن الحد',
                              (state.total - state.vendor!.minimumOrder)
                                  .grouped,
                              color: state.total < state.vendor!.minimumOrder
                                  ? palette.onHot
                                  : palette.ink,
                            ),
                        ],
                      ),
                    ),
                    if (state.error != null) ...[
                      const SizedBox(height: 8),
                      Text(state.error!,
                          style: TextStyle(fontSize: 13, color: palette.onHot)),
                    ],
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: state.saving ? null : _save,
                      child: state.saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('حفظ الفاتورة'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kv(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label,
              style: TextStyle(fontSize: 13, color: kPalette.muted)),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color ?? kPalette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// One line: boxes, public price, pharmacist price, discount, expiry - the
/// five fields the pharmacist asked for, in that order.
class _PurchaseLineTile extends ConsumerStatefulWidget {
  const _PurchaseLineTile({
    super.key,
    required this.input,
    required this.index,
  });

  final PurchaseLineInput input;
  final int index;

  @override
  ConsumerState<_PurchaseLineTile> createState() => _PurchaseLineTileState();
}

class _PurchaseLineTileState extends ConsumerState<_PurchaseLineTile> {
  late final TextEditingController _public;
  late final TextEditingController _pharmacist;
  late final TextEditingController _discount;
  late final TextEditingController _expiry;

  @override
  void initState() {
    super.initState();
    final input = widget.input;
    _public = TextEditingController(
        text: (input.publicPrice ?? input.item.salesPrice).plain);
    _pharmacist = TextEditingController(
        text: (input.pharmacistPrice ?? input.item.costPrice).plain);
    _discount = TextEditingController(
        text: input.discountPercent == null ? '' : '${input.discountPercent}');
    _expiry = TextEditingController(
        text: input.expiryDate.isEmpty ? input.item.expiryDate : input.expiryDate);
  }

  @override
  void dispose() {
    _public.dispose();
    _pharmacist.dispose();
    _discount.dispose();
    _expiry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final controller = ref.read(purchaseControllerProvider.notifier);
    final input = widget.input;
    final line = PurchaseLine.price(
      id: 'preview-${input.item.id}',
      item: input.item,
      packs: input.packs,
      bonus: input.bonus,
      salesPrice: input.publicPrice,
      costPrice: input.pharmacistPrice,
      tradeDiscountBasisPoints: (input.discountPercent ?? 0) * 100,
      expiryDate: input.expiryDate.isEmpty ? null : input.expiryDate,
    );

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(input.item.name,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: palette.ink)),
              ),
              MoneyText(line.lineTotal, size: 17),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              QtyStepper(
                value: input.packs,
                suffix: 'علبة',
                onChanged: (value) => controller.update(
                  widget.index,
                  (current) => current.copyWith(packs: value < 0 ? 0 : value),
                ),
              ),
              const Spacer(),
              Text('شريط ${line.parts}',
                  style: TextStyle(fontSize: 12, color: palette.muted)),
            ],
          ),
          const Divider(height: 20),
          Row(
            children: [
              Expanded(
                child: _field('الجمهور', _public, (text) {
                  final money = Money.tryParse(text);
                  if (money == null) return;
                  controller.update(widget.index,
                      (current) => current.copyWith(publicPrice: money));
                }),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _field('الصيدلي', _pharmacist, (text) {
                  final money = Money.tryParse(text);
                  if (money == null) return;
                  controller.update(widget.index,
                      (current) => current.copyWith(pharmacistPrice: money));
                }),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _field('خصم %', _discount, (text) {
                  final value = int.tryParse(text.replaceAll('%', '').trim());
                  controller.update(widget.index,
                      (current) => current.copyWith(discountPercent: value ?? 0));
                }),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: _field('الصلاحية', _expiry, (text) {
                  controller.update(widget.index,
                      (current) => current.copyWith(expiryDate: text.trim()));
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    ValueChanged<String> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(fontSize: 11, color: kPalette.muted)),
        const SizedBox(height: 3),
        TextField(
          controller: controller,
          onChanged: onChanged,
          style: TextStyle(fontSize: 14, color: kPalette.ink),
          decoration: const InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          ),
        ),
      ],
    );
  }
}
