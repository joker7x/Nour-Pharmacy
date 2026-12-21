import 'package:barcode/barcode.dart' as bc;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/doc_barcode.dart';
import '../../data/label_template.dart' show BarcodeSymbology;
import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';

/// باركود الفاتورة — the bar on the receipt, and on any invoice the phone
/// prints. The same choices as the label editor, because it is the same bar:
/// what it carries, which symbology, how tall, how much white beside it,
/// whether the code is written under it, and whether it is there at all.
///
/// The preview is drawn from the same encoder the PDF uses, so what he sees is
/// what goes on the paper.
class ReceiptBarcodeScreen extends ConsumerStatefulWidget {
  const ReceiptBarcodeScreen({super.key});

  @override
  ConsumerState<ReceiptBarcodeScreen> createState() =>
      _ReceiptBarcodeScreenState();
}

class _ReceiptBarcodeScreenState extends ConsumerState<ReceiptBarcodeScreen> {
  DocBarcode _spec = const DocBarcode();
  bool _loaded = false;
  String _custom = '';

  /// A number that looks like one of his, so the preview is the real thing.
  String get _sample => docBarcodeValue(
        _spec,
        number: '49250',
        total: '87.50',
        name: 'Ahmed Ali',
        custom: _custom,
      );

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final settings = await ref.read(storeProvider).appSettings();
    if (!mounted) return;
    setState(() {
      _spec = DocBarcode.decode(settings['barcode.receipt']);
      _loaded = true;
    });
  }

  Future<void> _save(DocBarcode next) async {
    setState(() => _spec = next);
    await ref
        .read(storeProvider)
        .setAppSetting('barcode.receipt', next.encodeAsString());
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return SubPage(
      title: 'باركود الفاتورة',
      subtitle: 'اللي بيتطبع على الفاتورة من الموبايل',
      back: '/settings',
      body: !_loaded
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              children: [
                _card(palette, [
                  Container(
                    height: 110,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(Radii.field),
                      border: Border.all(color: palette.line),
                    ),
                    child: Center(
                      child: CustomPaint(
                        painter: _BarPainter(_spec, _sample),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                  if (!_spec.on)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('البار مقفول: الفاتورة هتطلع من غيره.',
                          textAlign: TextAlign.end,
                          style: TextStyle(
                              fontSize: 11.5, color: palette.muted)),
                    ),
                ]),
                const SizedBox(height: 12),
                _card(palette, [
                  _toggle(palette, 'البار على الفاتورة', _spec.on,
                      (on) => _save(_spec.copyWith(on: on))),
                  _chips(palette, 'البار بيشيل إيه', [
                    for (final encode in DocBarcodeEncode.values)
                      (
                        switch (encode) {
                          DocBarcodeEncode.number => 'رقم الفاتورة',
                          DocBarcodeEncode.name => 'اسم العميل',
                          DocBarcodeEncode.total => 'الإجمالي',
                          DocBarcodeEncode.custom => 'من عندك',
                        },
                        _spec.encode == encode,
                        () => _save(_spec.copyWith(encode: encode)),
                      ),
                  ]),
                  if (_spec.encode == DocBarcodeEncode.custom)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: TextField(
                        controller: _customField(),
                        textAlign: TextAlign.end,
                        style: TextStyle(fontSize: 13, color: palette.ink),
                        onChanged: (value) {
                          _custom = value;
                          setState(() {});
                        },
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: 'اللي عايز البار يشيله',
                          hintStyle:
                              TextStyle(fontSize: 12, color: palette.muted),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(Radii.field),
                            borderSide: BorderSide(color: palette.line),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(Radii.field),
                            borderSide: BorderSide(color: palette.line),
                          ),
                        ),
                      ),
                    ),
                  _chips(palette, 'نوع البار', [
                    (
                      'CODE128',
                      _spec.symbology == BarcodeSymbology.code128,
                      () => _save(
                          _spec.copyWith(symbology: BarcodeSymbology.code128)),
                    ),
                    (
                      'EAN13',
                      _spec.symbology == BarcodeSymbology.ean13,
                      () => _save(
                          _spec.copyWith(symbology: BarcodeSymbology.ean13)),
                    ),
                    (
                      'CODE39',
                      _spec.symbology == BarcodeSymbology.code39,
                      () => _save(
                          _spec.copyWith(symbology: BarcodeSymbology.code39)),
                    ),
                  ]),
                  _stepper(palette, 'طول البار', '${_spec.heightMm.round()} مم',
                      onMinus: _spec.heightMm > 6
                          ? () => _save(
                              _spec.copyWith(heightMm: _spec.heightMm - 2))
                          : null,
                      onPlus: _spec.heightMm < 40
                          ? () => _save(
                              _spec.copyWith(heightMm: _spec.heightMm + 2))
                          : null),
                  _stepper(
                      palette, 'المسافة البيضا حواليه',
                      '${_spec.quietZoneMm.round()} مم',
                      onMinus: _spec.quietZoneMm > 1
                          ? () => _save(
                              _spec.copyWith(quietZoneMm: _spec.quietZoneMm - 1))
                          : null,
                      onPlus: _spec.quietZoneMm < 10
                          ? () => _save(
                              _spec.copyWith(quietZoneMm: _spec.quietZoneMm + 1))
                          : null),
                  _toggle(palette, 'الكود مكتوب تحت البار', _spec.showText,
                      (on) => _save(_spec.copyWith(showText: on))),
                  if (docBarcodeType(_spec.symbology, _sample) == null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'القيمة اللي البار بيشيلها مش مقروءة في النوع ده، '
                        'فمش هيتطبع. غيّر النوع أو اللي البار بيشيله.',
                        textAlign: TextAlign.end,
                        style: TextStyle(
                            fontSize: 11.5,
                            color: palette.onHot,
                            height: 1.4),
                      ),
                    ),
                ]),
                const SizedBox(height: 12),
                _card(palette, [
                  Text(
                    'الفاتورة بتتطبع من الموبايل، فالبار بيرسمه الموبايل. '
                    'الليبل وحده هو اللي بيرسمه الطابعة نفسها.',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                        fontSize: 11.5, color: palette.muted, height: 1.5),
                  ),
                ]),
              ],
            ),
    );
  }

  final Map<String, TextEditingController> _fields = {};

  TextEditingController _customField() =>
      _fields.putIfAbsent('custom', () => TextEditingController(text: _custom));

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Widget _card(Palette palette, List<Widget> children) => Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(Radii.field),
          border: Border.all(color: palette.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );

  Widget _toggle(
      Palette palette, String label, bool value, ValueChanged<bool> onChanged) {
    return Row(
      children: [
        Transform.scale(
          scale: 0.8,
          child: Switch(value: value, onChanged: onChanged),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(label,
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 12.5, color: palette.ink)),
        ),
      ],
    );
  }

  Widget _chips(
      Palette palette, String title, List<(String, bool, VoidCallback)> chips) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 11.5, color: palette.muted)),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.start,
            children: [
              for (final chip in chips)
                InkWell(
                  onTap: chip.$3,
                  borderRadius: BorderRadius.circular(Radii.pill),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: chip.$2 ? palette.tint : palette.surface,
                      borderRadius: BorderRadius.circular(Radii.pill),
                      border: Border.all(
                          color: chip.$2 ? palette.accent : palette.line),
                    ),
                    child: Text(chip.$1,
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight:
                                chip.$2 ? FontWeight.w700 : FontWeight.w500,
                            color: chip.$2 ? palette.accent : palette.ink)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepper(Palette palette, String title, String value,
      {VoidCallback? onMinus, VoidCallback? onPlus}) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 12.5, color: palette.ink)),
          ),
          const SizedBox(width: 8),
          _round(palette, Icons.remove, onMinus),
          Container(
            constraints: const BoxConstraints(minWidth: 64),
            alignment: Alignment.center,
            child: Text(value,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: palette.ink)),
          ),
          _round(palette, Icons.add, onPlus),
        ],
      ),
    );
  }

  Widget _round(Palette palette, IconData icon, VoidCallback? onTap) {
    final live = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.pill),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: live ? palette.tint : palette.surface,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(color: live ? palette.accent : palette.line),
        ),
        child: Icon(icon, size: 16, color: live ? palette.accent : palette.line),
      ),
    );
  }
}

/// The bar as he set it, drawn from the same encoder the PDF uses.
class _BarPainter extends CustomPainter {
  const _BarPainter(this.spec, this.value);

  final DocBarcode spec;
  final String value;

  @override
  void paint(Canvas canvas, Size size) {
    if (!spec.on || !size.width.isFinite || !size.height.isFinite) return;
    final type = docBarcodeType(spec.symbology, value);
    if (type == null) return;
    final quiet = spec.quietZoneMm * 8;
    final width = size.width - quiet * 2;
    if (width <= 0) return;
    final bars = type.make(value, width: width, height: size.height);
    final ink = Paint()..color = const Color(0xFF000000);
    for (final element in bars) {
      if (element is! bc.BarcodeBar || !element.black) continue;
      canvas.drawRect(
        Rect.fromLTWH(quiet + element.left, element.top,
            element.width.clamp(0.5, double.infinity), element.height),
        ink,
      );
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.spec != spec || old.value != value;
}
