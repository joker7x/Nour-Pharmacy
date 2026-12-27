import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/item_search.dart' show foldForSearch, matchesLoose;
import '../../data/providers.dart';
import '../../data/vendor_order.dart';
import '../../data/arabic_counts.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart' show todayKey;
import '../../widgets/sub_page.dart';
import '../../widgets/states.dart';

/// الموردون — page 11. The suppliers on file with what each one took this
/// month, all of it cash.
class SuppliersScreen extends ConsumerStatefulWidget {
  const SuppliersScreen({super.key});

  @override
  ConsumerState<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends ConsumerState<SuppliersScreen> {
  late Future<_SupplierData> _data;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  final TextEditingController _find = TextEditingController();
  String _needle = '';

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  Future<_SupplierData> _load() async {
    final store = ref.read(storeProvider);
    final vendors = await store.vendors();
    final now = DateTime.now();
    final start = DateTime(now.year, now.month);
    final invoices =
        await store.purchasesBetween(todayKey(start), todayKey(now));
    return _SupplierData(vendors: vendors, invoices: invoices);
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return FutureBuilder<_SupplierData>(
      future: _data,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final vendors = data?.vendors ?? const <Vendor>[];
        final invoices = data?.invoices ?? const <PurchaseInvoice>[];
        final month = invoices.fold(Money.zero,
            (Money sum, PurchaseInvoice inv) => sum + inv.grandTotal);
        final byVendor = <int, List<PurchaseInvoice>>{};
        for (final invoice in invoices) {
          byVendor.putIfAbsent(invoice.vendorId, () => []).add(invoice);
        }
        // The order he works in: the people he bought from this month first,
        // by what he spent, then everyone else by name — one shared function
        // with the purchase picker, so the two never disagree.
        final monthTotals = <int, int>{
          for (final entry in byVendor.entries)
            entry.key: _sum(entry.value).piasters
        };
        var rows = orderVendorsByActivity(vendors, monthTotals);
        if (_tab == 1) {
          rows = rows.where((v) => byVendor.containsKey(v.id)).toList();
        } else if (_tab == 2) {
          rows = [...vendors]..sort((a, b) => _sum(byVendor[b.id])
              .piasters
              .compareTo(_sum(byVendor[a.id]).piasters));
        }
        final needle = foldForSearch(_needle);
        if (needle.isNotEmpty) {
          rows = [
            for (final v in rows)
              if (matchesLoose(v.name, needle) ||
                  matchesLoose(v.shortname, needle) ||
                  matchesLoose(v.telephone, needle))
                v
          ];
        }
        // Where the ones he deals with end and the rest begin.
        final firstCold = _tab == 0 && needle.isEmpty
            ? rows.indexWhere((v) => !monthTotals.containsKey(v.id))
            : -1;

        return SubPage(
          title: '${kSuppliers.of(vendors.length)} · ${month.grouped} الشهر',
          subtitle: 'الموردون',
          actionIcon: Icons.add_rounded,
          onAction: _addVendor,
          tabs: [
            'الموردون ${vendors.length}',
            'فواتير الشهر ${invoices.length}',
            'الأكثر توريداً',
          ],
          tab: _tab,
          onTab: (value) => setState(() => _tab = value),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  controller: _find,
                  onChanged: (v) => setState(() => _needle = v.trim()),
                  style: TextStyle(fontSize: 13.5, color: palette.ink),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'ابحث باسم المورد أو رقمه',
                    hintStyle: TextStyle(fontSize: 13, color: palette.muted),
                    prefixIcon:
                        Icon(Icons.search_rounded, size: 18, color: palette.muted),
                    filled: true,
                    fillColor: palette.surface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 13),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                          color: palette.line.withValues(alpha: 0.7)),
                    ),
                  ),
                ),
              ),
              if (needle.trim().isNotEmpty)
                FilterLine(
                  label: 'بحث «${needle.trim()}»',
                  count: kSuppliers.of(rows.length),
                  onClear: () {
                    _find.clear();
                    setState(() => _needle = '');
                  },
                ),
              Expanded(
                child: rows.isEmpty
                    ? EmptyState(
                        icon: Icons.local_shipping_rounded,
                        title: 'مفيش ${kSuppliers.many} لسه',
                        reason: needle.trim().isEmpty
                            ? null
                            : 'بحث «${needle.trim()}»',
                      )
                    : ListView.builder(
                        padding: EdgeInsets.zero,
                        itemCount: rows.length + (firstCold > 0 ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (firstCold > 0) {
                            if (index == firstCold) {
                              return Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 14, 16, 6),
                                child: Text('باقي الموردين',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: palette.muted)),
                              );
                            }
                            if (index > firstCold) index -= 1;
                          }
                          final vendor = rows[index];
                          final theirs =
                              byVendor[vendor.id] ?? const <PurchaseInvoice>[];
                          final last = theirs.isEmpty ? null : theirs.first;
                          // A supplier with nothing this month is not an error and
                          // is not a zero: he reads a name and the last time he
                          // dealt with them. Ten rows of «مفيش فواتير الشهر» and
                          // 0.00 look like something is broken.
                          final cold = theirs.isEmpty;
                          return ListRow(
                            title: vendor.name,
                            subtitle: last == null
                                ? 'لسه مفيش فواتير'
                                : (cold
                                    ? 'آخر فاتورة ${_short(last.invoiceDate)}'
                                    : 'آخر فاتورة ${_short(last.invoiceDate)} · ${theirs.length} فواتير · كاش'),
                            value: cold ? '' : _sum(theirs).grouped,
                            caption: cold ? '' : 'الشهر',
                            onTap: () => _editVendor(vendor),
                          );
                        },
                      ),
              ),
            ],
          ),
          footer: PageAction(
            label: 'مورد جديد',
            icon: Icons.add_rounded,
            onPressed: _addVendor,
          ),
        );
      },
    );
  }

  Money _sum(List<PurchaseInvoice>? invoices) => (invoices ?? const []).fold(
      Money.zero, (Money sum, PurchaseInvoice inv) => sum + inv.grandTotal);

  String _short(String iso) {
    final parts = iso.split('-');
    if (parts.length >= 3) return '${parts[2]}/${parts[1]}';
    return iso;
  }

  Future<void> _editVendor(Vendor vendor) => _vendorSheet(existing: vendor);

  Future<void> _addVendor() => _vendorSheet();

  /// One sheet for a new supplier and for one he is fixing: same fields, same
  /// save, and an existing supplier keeps its id so its invoices stay its own.
  Future<void> _vendorSheet({Vendor? existing}) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final phone = TextEditingController(text: existing?.telephone ?? '');
    final minimum = TextEditingController(
        text: existing == null ? '' : existing.minimumOrder.plain);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
            18, 16, 18, MediaQuery.of(sheetContext).viewInsets.bottom + 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(existing == null ? 'مورد جديد' : 'تعديل المورد',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: kPalette.ink)),
            const SizedBox(height: 14),
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'اسم المورد'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'التليفون'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: minimum,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'الحد الأدنى للطلب'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 50,
              child: FilledButton(
                onPressed: () async {
                  final vendorName = name.text.trim();
                  if (vendorName.isEmpty) return;
                  final store = ref.read(storeProvider);
                  var nextId = existing?.id;
                  if (nextId == null) {
                    final all = await store.vendors();
                    nextId = all.isEmpty
                        ? 1
                        : all.map((v) => v.id).reduce((a, b) => a > b ? a : b) +
                            1;
                  }
                  await store.upsertVendor(Vendor(
                    id: nextId,
                    name: vendorName,
                    telephone: phone.text.trim(),
                    minimumOrder:
                        Money.tryParse(minimum.text.trim()) ?? Money.zero,
                  ));
                  if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                  if (mounted) {
                    setState(() {
                      _data = _load();
                    });
                  }
                },
                child: Text(existing == null ? 'حفظ المورد' : 'حفظ التعديل'),
              ),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    phone.dispose();
    minimum.dispose();
  }
}

class _SupplierData {
  const _SupplierData({required this.vendors, required this.invoices});
  final List<Vendor> vendors;
  final List<PurchaseInvoice> invoices;
}
