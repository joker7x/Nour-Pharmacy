import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/barcode_sheet.dart';
import '../../widgets/common.dart';
import 'sale_controller.dart';

class SaleScreen extends ConsumerStatefulWidget {
  const SaleScreen({super.key});

  @override
  ConsumerState<SaleScreen> createState() => _SaleScreenState();
}

class _SaleScreenState extends ConsumerState<SaleScreen> {
  final TextEditingController _search = TextEditingController();
  List<Item> _results = const [];

  @override
  void dispose() {
    _search.dispose();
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
    ref.read(saleControllerProvider.notifier).addItem(item);
  }

  Future<void> _pay() async {
    final ticket = await ref.read(saleControllerProvider.notifier).save(
          shiftId: ref.read(shiftIdProvider),
          cashier: 'محمد',
        );
    if (ticket == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم حفظ فاتورة ${ticket.ticketNumber} '
          'بمبلغ ${ticket.grandTotal.grouped}')),
    );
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
                    icon: const Icon(Icons.arrow_forward_ios, size: 18),
                    color: palette.ink,
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('بيع جديد',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: palette.ink,
                            letterSpacing: -0.6,
                          )),
                      Text(
                        quote.isEmpty ? 'فاتورة جديدة' : '${quote.itemCount} أصناف',
                        style: TextStyle(fontSize: 12, color: palette.muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      textInputAction: TextInputAction.search,
                      onChanged: _searchItems,
                      decoration: const InputDecoration(
                        hintText: 'ابحث بالاسم أو الباركود',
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
            ),
            if (_results.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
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
                            '${item.itemCode} · ${item.salesPrice.grouped} ج.م · '
                            '${item.stockPacks} علبة',
                            style:
                                TextStyle(fontSize: 12, color: palette.muted),
                          ),
                          trailing: Icon(Icons.add_circle,
                              color: palette.accent),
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
                      ),
                    ),
            ),
            if (!quote.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text('طريقة الدفع',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: palette.ink)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: Segmented(
                              labels: const ['كاش', 'فيزا', 'آجل'],
                              value: switch (state.paymentMethod) {
                                'card' => 1,
                                'credit' => 2,
                                _ => 0,
                              },
                              onChanged: (index) => controller.setPayment(
                                  ['cash', 'card', 'credit'][index]),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Panel(
                      child: Column(
                        children: [
                          _TotalRow(label: 'الإجمالي', money: quote.subtotal),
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
                              MoneyText(quote.grandTotal, size: 22),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (state.error != null) ...[
                      const SizedBox(height: 8),
                      Text(state.error!,
                          style: TextStyle(
                              fontSize: 13, color: palette.danger)),
                    ],
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: state.saving ? null : _pay,
                      child: state.saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text('الدفع · '),
                                Text(quote.grandTotal.grouped),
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
  });

  final SaleLine line;
  final SaleLineDraft draft;
  final int index;

  @override
  ConsumerState<_CartLine> createState() => _CartLineState();
}

class _CartLineState extends ConsumerState<_CartLine> {
  SaleUnit _unit = SaleUnit.pack;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final controller = ref.read(saleControllerProvider.notifier);
    final line = widget.line;
    final draft = widget.draft;
    final divisible = draft.item.isDivisible;

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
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
                      'علبة ${line.salesPrice.grouped}'
                      '${divisible ? ' · شريط ${line.unitPrice.grouped}' : ''}',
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
              if (divisible)
                Segmented(
                  labels: const ['علبة', 'شريط'],
                  value: _unit == SaleUnit.pack ? 0 : 1,
                  onChanged: (index) =>
                      setState(() => _unit = index == 0 ? SaleUnit.pack : SaleUnit.strip),
                ),
              const Spacer(),
              QtyStepper(
                value: _unit == SaleUnit.pack ? draft.packs : draft.units,
                suffix: _unit == SaleUnit.pack ? 'علبة' : 'شريط',
                onChanged: (value) => _unit == SaleUnit.pack
                    ? controller.setPacks(widget.index, value)
                    : controller.setUnits(widget.index, value),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<int>(
                onSelected: (value) => controller.setDiscount(widget.index, value),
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
                    color: line.discount.isZero ? palette.tint : palette.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: palette.line),
                  ),
                  child: Text(
                    line.discount.isZero
                        ? 'خصم'
                        : 'خصم ${line.discountPercent.toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: line.discount.isZero ? palette.muted : palette.danger,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.money,
    this.color,
    this.negative = false,
  });

  final String label;
  final Money money;
  final Color? color;
  final bool negative;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label,
            style: TextStyle(fontSize: 13, color: kPalette.muted)),
        const Spacer(),
        MoneyText(
          negative ? money : money,
          size: 15,
          color: color,
        ),
      ],
    );
  }
}
