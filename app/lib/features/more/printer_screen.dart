import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';
import '../../data/arabic_counts.dart';
import '../../data/label_printer.dart';
import '../../data/printer_usb.dart';
import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';

/// الطابعة — what the phone's USB socket actually sees, and one test label to
/// prove the printer answers.
///
/// The cable is the open question: an OTG adapter that only charges looks
/// exactly like an empty socket from here, so the screen says which it is
/// instead of guessing.
class PrinterScreen extends ConsumerStatefulWidget {
  const PrinterScreen({super.key, this.printer = const UsbPrinter()});

  final UsbPrinter printer;

  @override
  ConsumerState<PrinterScreen> createState() => _PrinterScreenState();
}

class _PrinterScreenState extends ConsumerState<PrinterScreen> {
  bool _loading = true;
  List<UsbDeviceInfo> _devices = const [];
  String? _outcome;
  bool _sending = false;
  int _rotation = 0;

  @override
  void initState() {
    super.initState();
    _refresh();
    _loadRotation();
  }

  Future<void> _loadRotation() async {
    final settings = await ref.read(storeProvider).appSettings();
    if (!mounted) return;
    setState(() =>
        _rotation = int.tryParse(settings['printer.rotation'] ?? '') ?? 0);
  }

  Future<void> _setRotation(int value) async {
    await ref.read(storeProvider).setAppSetting('printer.rotation', '$value');
    if (!mounted) return;
    setState(() => _rotation = value);
  }

  /// One label for a real item off his shelf, so the barcode can be scanned at
  /// the counter without burning a whole strip.
  Future<void> _printSampleItem() async {
    final device = _printer;
    if (device == null) return;
    setState(() {
      _sending = true;
      _outcome = null;
    });
    final store = ref.read(storeProvider);
    final items = await store.allItems();
    final withBarcode = items
        .where((i) => (i.barcode ?? '').isNotEmpty)
        .toList();
    final item = withBarcode.isNotEmpty
        ? withBarcode.first
        : (items.isNotEmpty
            ? items.first
            : Item(
                id: 0,
                itemCode: '1234567890128',
                name: 'صنف تجربة',
                salesPrice: Money.parse('1.00'),
                costPrice: Money.zero,
              ));
    final settings = await store.appSettings();
    final shop = (settings['shop_name'] ?? '').trim();
    final result = await const LabelPrinter().print(
      store: store,
      item: item,
      copies: 1,
      pharmacy: shop.isEmpty ? 'صيدلية النور' : shop,
    );
    if (!mounted) return;
    setState(() {
      _sending = false;
      _outcome = result.ok
          ? 'ليبل ${item.name} · ${groupDigits(result.bytes)} بايت · كود ${item.itemCode}'
          : 'مقدرتش أطبع: ${result.message ?? 'مفيش رد'}';
    });
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    final devices = await widget.printer.devices();
    if (!mounted) return;
    setState(() {
      _devices = devices;
      _loading = false;
    });
  }

  UsbDeviceInfo? get _printer =>
      _devices.where((device) => device.canPrint).firstOrNull;

  /// A real barcode off his own shelf, so the test label is something the
  /// scanner at the counter can read back.
  Future<void> _printTest() async {
    final device = _printer;
    if (device == null) return;
    setState(() {
      _sending = true;
      _outcome = null;
    });
    final settings = await ref.read(storeProvider).appSettings();
    final shop = (settings['shop_name'] ?? '').trim();
    final result = await const LabelPrinter().printTestLabel(
      store: ref.read(storeProvider),
      pharmacy: shop.isEmpty ? 'صيدلية النور' : shop,
    );
    if (!mounted) return;
    setState(() {
      _sending = false;
      _outcome = result.ok
          ? 'اتبعت للطابعة: ${groupDigits(result.bytes)} بايت على ${result.device}'
          : 'مقدرتش أطبع: ${result.message ?? 'مفيش رد'}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final printer = _printer;
    return SubPage(
      title: 'الطابعة',
      subtitle: _loading
          ? 'بيدور على الأجهزة'
          : _devices.isEmpty
              ? 'مفيش جهاز متوصل'
              : '${kDevices.of(_devices.length)} على السلك',
      actionIcon: Icons.refresh,
      onAction: _refresh,
      // The label itself: every line, every size, every number the printer
      // takes. One tap from here, and the preview is the same bitmap that goes
      // down the cable.
      extraActions: [
        InkWell(
          onTap: () => context.push('/label'),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(Icons.tune, size: 18, color: kPalette.ink),
          ),
        ),
      ],
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, _devices.isEmpty && !_loading ? 120 : 8, 16, 16),
        children: [
          if (_loading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text('بيدور…',
                    style: TextStyle(fontSize: 13, color: palette.muted)),
              ),
            )
          else if (_devices.isEmpty)
            _empty(palette)
          else
            for (final device in _devices) _deviceRow(device, palette),
          const SizedBox(height: 16),
          if (_outcome != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _outcome!.startsWith('اتبعت')
                    ? palette.tint
                    : palette.hot,
                borderRadius: BorderRadius.circular(Radii.field),
              ),
              child: Text(
                _outcome!,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _outcome!.startsWith('اتبعت')
                        ? palette.ink
                        : palette.onHot),
              ),
            ),
        ],
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Which way the label comes out is the printer's business, not
          // something to guess at: he tries one and the app remembers it.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final turn in const [0, 90, 180, 270])
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: InkWell(
                    onTap: () => _setRotation(turn),
                    borderRadius: BorderRadius.circular(Radii.pill),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _rotation == turn ? palette.tint : palette.surface,
                        borderRadius: BorderRadius.circular(Radii.pill),
                        border: Border.all(
                            color: _rotation == turn
                                ? palette.accent
                                : palette.line),
                      ),
                      child: Text('$turn°',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: _rotation == turn
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: _rotation == turn
                                  ? palette.accent
                                  : palette.ink)),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (printer != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                // The size is two numbers either side of a sign: kept in its
                // own direction so it does not read 25 × 38 in Arabic.
                'هيبعت ليبل \u206638 × 25\u2069 على ${printer.name}',
                style: TextStyle(fontSize: 11, color: palette.muted),
              ),
            ),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: printer == null || _sending ? null : _printTest,
              icon: const Icon(Icons.print_outlined, size: 18),
              label: Text(_sending ? 'بيبعت…' : 'اطبع ليبل تجربة'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: printer == null || _sending ? null : _printSampleItem,
              icon: const Icon(Icons.qr_code_2, size: 18),
              label: const Text('جرّب باركود صنف من الرف'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _empty(Palette palette) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.field),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('مفيش جهاز متوصل',
              textAlign: TextAlign.end,
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: palette.ink)),
          const SizedBox(height: 6),
          Text(
            'الموبايل مش شايف أي حاجة على منفذ USB. لو الطابعة مولعة ومتوصلة، '
            'يبقى الوصلة نفسها مش بتوصّل بيانات — جرّب وصلة OTG تانية.',
            textAlign: TextAlign.end,
            style: TextStyle(fontSize: 12, color: palette.muted, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _deviceRow(UsbDeviceInfo device, Palette palette) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.field),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                device.canPrint ? Icons.print_outlined : Icons.usb,
                size: 18,
                color: device.canPrint ? palette.accent : palette.muted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  device.name.isEmpty ? device.deviceName : device.name,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: palette.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _line('Vendor', '0x${device.vendorHex}', palette),
          _line('Product', '0x${device.productHex}', palette),
          _line('Interface', '${device.interfaceClass}', palette),
          _line(
            'Bulk OUT',
            device.bulkOut >= 0
                ? '0x${device.bulkOut.toRadixString(16).padLeft(2, '0').toUpperCase()}'
                : 'مفيش — الجهاز مش طابعة',
            palette,
          ),
          _line('الإذن', device.hasPermission ? 'متاخد' : 'هيتطلب عند الطباعة',
              palette),
        ],
      ),
    );
  }

  Widget _line(String label, String value, Palette palette) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Text(label,
              style: TextStyle(fontSize: 11, color: palette.muted)),
          const Spacer(),
          Text(value,
              style: TextStyle(fontSize: 11.5, color: palette.ink)),
        ],
      ),
    );
  }
}

const kDevices = Counted(one: 'جهاز', two: 'جهازين', many: 'أجهزة');
