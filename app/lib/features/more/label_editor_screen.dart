import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/arabic_counts.dart';
import '../../data/label_bitmap.dart';
import '../../data/label_printer.dart';
import '../../data/label_render.dart';
import '../../data/label_tspl.dart';
import '../../data/label_template.dart';
import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';

/// الليبل — every part of it, in his hands.
///
/// The preview is not a drawing of the label: it is the very bitmap the job
/// carries, turned into a picture, so what he sees on the screen is what comes
/// out of the printer. Change anything and the picture is redrawn from the same
/// code the print button uses.
///
/// The order of the lines is the order of the list: the first row prints at the
/// top of the label. Nothing here invents a number: the millimetres, the dots
/// and the copies are all his.
class LabelEditorScreen extends ConsumerStatefulWidget {
  const LabelEditorScreen({super.key});

  @override
  ConsumerState<LabelEditorScreen> createState() => _LabelEditorScreenState();
}

class _LabelEditorScreenState extends ConsumerState<LabelEditorScreen> {
  bool _loading = true;
  bool _printing = false;
  LabelTemplate _template = const LabelTemplate(name: 'ليبل صنف');
  List<LabelTemplate> _saved = const [];
  String _defaultName = '';
  int _deviceRotation = 0;
  String _shop = 'صيدلية النور';
  LabelBitmap? _label;
  int _draws = 0;
  int? _open;
  final TextEditingController _name = TextEditingController(text: 'ليبل صنف');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    for (final controller in _barcodeControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final store = ref.read(storeProvider);
    final settings = await store.appSettings();
    final saved = LabelTemplate.decodeAll(settings['label.templates'] ?? '');
    final wanted = settings['label.default'] ?? '';
    final chosen = saved.where((t) => t.name == wanted).toList();
    final start = chosen.isNotEmpty
        ? chosen.first
        : (saved.isNotEmpty ? saved.first : const LabelTemplate(name: 'ليبل صنف'));
    final shop = (settings['shop_name'] ?? '').trim();
    if (!mounted) return;
    setState(() {
      _saved = saved;
      _template = start;
      _defaultName = chosen.isNotEmpty ? wanted : (saved.isEmpty ? '' : start.name);
      _deviceRotation = int.tryParse(settings['printer.rotation'] ?? '') ?? 0;
      _shop = shop.isEmpty ? 'صيدلية النور' : shop;
      _name.text = start.name;
      // The barcode block is the one he came here for: it opens with the page
      // instead of waiting behind a chevron he has to find.
      final bar = start.fields.indexWhere(
          (field) => field.kind == LabelFieldKind.barcode);
      _open = bar >= 0 ? bar : null;
      _loading = false;
    });
    await _draw();
  }

  /// The label as it will print, drawn from the template he is looking at.
  Future<void> _draw() async {
    final ticket = ++_draws;
    final template = _template.copyWith(rotation: _deviceRotation);
    // The preview draws the bar itself, so what he sees is what comes out.
    final label = await renderLabel(template, _values, drawBars: true);
    // A slower draw that lands after a newer one must not overwrite it.
    if (!mounted || ticket != _draws) return;
    setState(() => _label = label);
  }

  LabelValues get _values => LabelValues(
        pharmacy: _shop,
        itemName: 'أوجمنتين 1 جم',
        price: '87.50 جم',
        code: '6224008407430',
        expiry: '06/2028',
        batch: 'B1234',
      );

  void _set(LabelTemplate next) {
    setState(() => _template = next);
    _draw();
  }

  void _setField(int index, LabelField field) {
    final fields = [..._template.fields];
    fields[index] = field;
    _set(_template.copyWith(fields: fields));
  }

  void _move(int index, int by) {
    final at = index + by;
    if (at < 0 || at >= _template.fields.length) return;
    final fields = [..._template.fields];
    final field = fields.removeAt(index);
    fields.insert(at, field);
    setState(() => _open = at);
    _set(_template.copyWith(fields: fields));
  }

  Future<void> _save() async {
    final name = _name.text.trim().isEmpty ? 'ليبل صنف' : _name.text.trim();
    final template = _template.copyWith(name: name);
    final list = [..._saved.where((t) => t.name != name), template];
    final store = ref.read(storeProvider);
    await store.setAppSetting('label.templates', LabelTemplate.encodeAll(list));
    final asDefault =
        _defaultName.isEmpty || _defaultName == name ? name : _defaultName;
    await store.setAppSetting('label.default', asDefault);
    if (!mounted) return;
    setState(() {
      _saved = list;
      _template = template;
      _defaultName = asDefault;
    });
    _say('الليبل «$name» اتحفظ${asDefault == name ? ' وبقى الافتراضي' : ''}');
  }

  Future<void> _setDefault(String name) async {
    await ref.read(storeProvider).setAppSetting('label.default', name);
    if (!mounted) return;
    setState(() => _defaultName = name);
    _say('«$name» بقى الليبل الافتراضي');
  }

  Future<void> _delete(String name) async {
    final list = _saved.where((t) => t.name != name).toList();
    final store = ref.read(storeProvider);
    await store.setAppSetting('label.templates', LabelTemplate.encodeAll(list));
    final nextDefault = _defaultName == name
        ? (list.isEmpty ? '' : list.first.name)
        : _defaultName;
    await store.setAppSetting('label.default', nextDefault);
    if (!mounted) return;
    setState(() {
      _saved = list;
      _defaultName = nextDefault;
    });
    _say('الليبل «$name» اتشال');
  }

  Future<void> _print() async {
    setState(() => _printing = true);
    final result = await const LabelPrinter().printTestLabel(
      store: ref.read(storeProvider),
      pharmacy: _shop,
      template: _template,
    );
    if (!mounted) return;
    setState(() => _printing = false);
    _say(result.ok
        ? 'اتبعت للطابعة: ${groupDigits(result.bytes)} بايت'
        : 'مقدرتش أطبع: ${result.message ?? 'مفيش رد'}');
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(message,
            textDirection: TextDirection.rtl,
            style: const TextStyle(fontSize: 13)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: kPalette.ink,
      ));
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return SubPage(
      title: 'الليبل',
      subtitle: _loading ? 'بيحمّل' : _template.name,
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              children: [
                _previewCard(palette),
                const SizedBox(height: 14),
                _paperSection(palette),
                const SizedBox(height: 14),
                _fieldsSection(palette),
                const SizedBox(height: 14),
                _printerSection(palette),
                const SizedBox(height: 14),
                _templatesSection(palette),
              ],
            ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _printing ? null : _print,
              icon: const Icon(Icons.print_outlined, size: 18),
              label: Text(_printing ? 'بيبعت…' : 'اطبع الليبل ده'),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 92,
                child: OutlinedButton(
                  onPressed: _save,
                  child: const Text('احفظ'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _name,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 13, color: palette.ink),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'اسم الليبل',
                    hintStyle: TextStyle(fontSize: 12, color: palette.muted),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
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
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- preview

  Widget _previewCard(Palette palette) {
    final sideways = _deviceRotation % 180 != 0;
    final wide = sideways ? _template.heightMm : _template.widthMm;
    final high = sideways ? _template.widthMm : _template.heightMm;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.field),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 150,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF2A2F36),
              borderRadius: BorderRadius.circular(Radii.field),
            ),
            child: Center(
              child: AspectRatio(
                aspectRatio: wide / high,
                child: _label == null
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : CustomPaint(
                        painter: _LabelPainter(_label!),
                        child: const SizedBox.expand(),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '$_dotsWide × $_dotsHigh نقطة',
                style: TextStyle(fontSize: 11, color: palette.muted),
              ),
              const Spacer(),
              Text(
                // The size is two numbers either side of a sign: kept in its
                // own direction so it does not read 25 × 38 in Arabic.
                '\u2066$wide × $high\u2069 مم · الاتجاه $_deviceRotation°',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: palette.ink),
              ),
            ],
          ),
        ],
      ),
    );
  }

  int get _dotsWide =>
      ((_deviceRotation % 180 != 0 ? _template.heightMm : _template.widthMm) * 8)
          .round();
  int get _dotsHigh =>
      ((_deviceRotation % 180 != 0 ? _template.widthMm : _template.heightMm) * 8)
          .round();

  // ------------------------------------------------------------------ paper

  Widget _paperSection(Palette palette) {
    const presets = <(int, double, String)>[
      (38, 25, '38 × 25'),
      (40, 25, '40 × 25'),
      (50, 30, '50 × 30'),
      // His own roll, from the label software he set up by hand: a 41 × 28 mm
      // page carrying two 38 × 12.5 mm labels with no gaps.
      (38, 12.5, '38 × 12.5 (رول ركنززن)'),
    ];
    final onPreset = presets.any((p) =>
        _template.widthMm == p.$1 && _template.heightMm == p.$2);
    return _card(palette, 'الورق', [
      _chipsRow(palette, 'مقاس الليبل', [
        for (final preset in presets)
          (
            preset.$3,
            _template.widthMm == preset.$1 && _template.heightMm == preset.$2,
            () => _set(_template.copyWith(
                widthMm: preset.$1, heightMm: preset.$2, gapMm: 0)),
          ),
        (
          'مقاس من عندك',
          !onPreset,
          () => _set(_template.copyWith(autoFit: false)),
        ),
      ]),
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
          children: [
            Transform.scale(
              scale: 0.8,
              child: Switch(
                value: _template.autoFit,
                onChanged: (on) => _set(_template.copyWith(autoFit: on)),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'الليبل يظبط نفسه على المقاس',
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 12.5, color: palette.ink),
              ),
            ),
          ],
        ),
      ),
      _stepper(
        palette,
        'العرض',
        '${_template.widthMm} مم',
        onMinus: _template.widthMm > 20
            ? () => _set(_template.copyWith(widthMm: _template.widthMm - 2))
            : null,
        onPlus: _template.widthMm < 80
            ? () => _set(_template.copyWith(widthMm: _template.widthMm + 2))
            : null,
      ),
      _stepper(
        palette,
        'الطول',
        '${_template.heightMm} مم',
        onMinus: _template.heightMm > 15
            ? () => _set(_template.copyWith(heightMm: _template.heightMm - 2))
            : null,
        onPlus: _template.heightMm < 80
            ? () => _set(_template.copyWith(heightMm: _template.heightMm + 2))
            : null,
      ),
      _stepper(
        palette,
        'المسافة بين الليبلات',
        '${_template.gapMm} مم',
        onMinus: _template.gapMm > 0
            ? () => _set(_template.copyWith(gapMm: _template.gapMm - 1))
            : null,
        onPlus: _template.gapMm < 10
            ? () => _set(_template.copyWith(gapMm: _template.gapMm + 1))
            : null,
      ),
    ]);
  }

  // ----------------------------------------------------------------- fields

  Widget _fieldsSection(Palette palette) {
    final missing = LabelFieldKind.values
        .where((kind) => !_template.fields.any((f) => f.kind == kind))
        .toList();
    return _card(palette, 'ترتيب السطور', [
      for (var i = 0; i < _template.fields.length; i++)
        _fieldRow(palette, i, _template.fields[i]),
      if (missing.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.start,
            children: [
              for (final kind in missing)
                ActionChip(
                  label: Text('+ ${LabelField(kind: kind).label}',
                      style: TextStyle(fontSize: 11.5, color: palette.accent)),
                  backgroundColor: palette.tint,
                  side: BorderSide(color: palette.line),
                  onPressed: () => _set(_template.copyWith(fields: [
                    ..._template.fields,
                    LabelField(kind: kind, height: 46, fontSize: 13),
                  ])),
                ),
            ],
          ),
        ),
    ]);
  }

  Widget _fieldRow(Palette palette, int index, LabelField field) {
    final open = _open == index;
    final isBar = field.kind == LabelFieldKind.barcode;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        color: open ? palette.tint : palette.surface,
        borderRadius: BorderRadius.circular(Radii.field),
        border: Border.all(color: open ? palette.accent : palette.line),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _open = open ? null : index),
            borderRadius: BorderRadius.circular(Radii.field),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
              child: Row(
                children: [
                  Transform.scale(
                    scale: 0.8,
                    child: Switch(
                      value: field.visible,
                      onChanged: (on) =>
                          _setField(index, field.copyWith(visible: on)),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      field.label,
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            field.visible ? FontWeight.w700 : FontWeight.w500,
                        color: field.visible ? palette.ink : palette.muted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // With the label laying itself out there is no size for him
                  // to read or work out: the paper decides it.
                  if (!_template.autoFit)
                    Text(
                      isBar
                          ? '${field.height} نقطة'
                          : '${field.fontSize.round()}',
                      style: TextStyle(fontSize: 11, color: palette.muted),
                    ),
                  InkWell(
                    onTap: index == 0 ? null : () => _move(index, -1),
                    child: SizedBox(
                      width: 22,
                      height: 30,
                      child: Icon(Icons.keyboard_arrow_up,
                          size: 18,
                          color: index == 0 ? palette.line : palette.muted),
                    ),
                  ),
                  InkWell(
                    onTap: index == _template.fields.length - 1
                        ? null
                        : () => _move(index, 1),
                    child: SizedBox(
                      width: 22,
                      height: 30,
                      child: Icon(Icons.keyboard_arrow_down,
                          size: 18,
                          color: index == _template.fields.length - 1
                              ? palette.line
                              : palette.muted),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isBar) ...[
                    _stepper(
                      palette,
                      'طول البار',
                      '${field.height} نقطة',
                      onMinus: field.height > 20
                          ? () => _setField(index,
                              field.copyWith(height: field.height - 4))
                          : null,
                      onPlus: field.height < 120
                          ? () => _setField(index,
                              field.copyWith(height: field.height + 4))
                          : null,
                    ),
                    _stepper(
                      palette,
                      'المسافة البيضا حواليه',
                      '${field.quietZone} نقطة',
                      onMinus: field.quietZone > 4
                          ? () => _setField(index,
                              field.copyWith(quietZone: field.quietZone - 2))
                          : null,
                      onPlus: field.quietZone < 40
                          ? () => _setField(index,
                              field.copyWith(quietZone: field.quietZone + 2))
                          : null,
                    ),
                    _chipsRow(palette, 'البار بيشيل إيه', [
                      for (final encode in BarcodeEncode.values)
                        (
                          switch (encode) {
                            BarcodeEncode.itemBarcode => 'باركود الصنف',
                            BarcodeEncode.itemCode => 'كود الصنف',
                            BarcodeEncode.composite => 'الكل في البار',
                            BarcodeEncode.price => 'السعر',
                            BarcodeEncode.name => 'الاسم',
                            BarcodeEncode.custom => 'من عندك',
                          },
                          field.encode == encode,
                          () => _setField(index, field.copyWith(encode: encode)),
                        ),
                    ]),
                    if (field.encode == BarcodeEncode.composite)
                      _compositeNote(palette, field),
                    if (field.encode == BarcodeEncode.custom)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: TextField(
                          controller: _barcodeText(field.text),
                          textAlign: TextAlign.end,
                          style: TextStyle(fontSize: 13, color: palette.ink),
                          onChanged: (value) =>
                              _setField(index, field.copyWith(text: value)),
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
                    _chipsRow(palette, 'نوع البار', [
                      (
                        'CODE128',
                        field.symbology == BarcodeSymbology.code128,
                        () => _setField(index,
                            field.copyWith(symbology: BarcodeSymbology.code128)),
                      ),
                      (
                        'EAN13',
                        field.symbology == BarcodeSymbology.ean13,
                        () => _setField(index,
                            field.copyWith(symbology: BarcodeSymbology.ean13)),
                      ),
                      (
                        'CODE39',
                        field.symbology == BarcodeSymbology.code39,
                        () => _setField(index,
                            field.copyWith(symbology: BarcodeSymbology.code39)),
                      ),
                    ]),
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          Transform.scale(
                            scale: 0.8,
                            child: Switch(
                              value: field.showText,
                              onChanged: (on) => _setField(
                                  index, field.copyWith(showText: on)),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text('الكود يتطبع مكتوب تحت البار',
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                    fontSize: 12.5, color: palette.ink)),
                          ),
                        ],
                      ),
                    ),
                    if (!symbologyAccepts(field.symbology, _values.forField(field)))
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'الكود اللي في السطر ده مش مقروء في النوع ده، '
                          'فالبار مش هيتطبع — غيّر النوع أو اللي البار بيشيله.',
                          textAlign: TextAlign.end,
                          style: TextStyle(
                              fontSize: 11,
                              color: palette.onHot,
                              height: 1.4),
                        ),
                      ),
                    Text(
                      'البار بيرسمه الطابعة نفسها، مش صورة من الموبايل — '
                      'عشان القارئ يقراه.',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                          fontSize: 11, color: palette.muted, height: 1.4),
                    ),
                  ] else ...[
                    _stepper(
                      palette,
                      'حجم الخط',
                      '${field.fontSize.round()}',
                      onMinus: field.fontSize > 8
                          ? () => _setField(index,
                              field.copyWith(fontSize: field.fontSize - 1))
                          : null,
                      onPlus: field.fontSize < 60
                          ? () => _setField(index,
                              field.copyWith(fontSize: field.fontSize + 1))
                          : null,
                    ),
                    if (field.kind == LabelFieldKind.freeText)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: TextField(
                          controller: TextEditingController(text: field.text),
                          textAlign: TextAlign.end,
                          style:
                              TextStyle(fontSize: 13, color: palette.ink),
                          onChanged: (value) =>
                              _setField(index, field.copyWith(text: value)),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: 'اكتب السطر اللي عايزه',
                            hintStyle: TextStyle(
                                fontSize: 12, color: palette.muted),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            border: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(Radii.field),
                              borderSide: BorderSide(color: palette.line),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(Radii.field),
                              borderSide: BorderSide(color: palette.line),
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          for (final align in LabelAlign.values)
                            Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                child: InkWell(
                                  onTap: () => _setField(
                                      index, field.copyWith(align: align)),
                                  borderRadius:
                                      BorderRadius.circular(Radii.pill),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 6),
                                    decoration: BoxDecoration(
                                      color: field.align == align
                                          ? palette.tint
                                          : palette.surface,
                                      borderRadius:
                                          BorderRadius.circular(Radii.pill),
                                      border: Border.all(
                                          color: field.align == align
                                              ? palette.accent
                                              : palette.line),
                                    ),
                                    child: Text(
                                      switch (align) {
                                        LabelAlign.start => 'يمين',
                                        LabelAlign.center => 'وسط',
                                        LabelAlign.end => 'شمال',
                                      },
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: field.align == align
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: field.align == align
                                            ? palette.accent
                                            : palette.ink,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- printer

  Widget _printerSection(Palette palette) {
    return _card(palette, 'الطابعة', [
      _stepper(
        palette,
        'النسخ',
        '${_template.copies}',
        onMinus: _template.copies > 1
            ? () => _set(_template.copyWith(copies: _template.copies - 1))
            : null,
        onPlus: _template.copies < 9
            ? () => _set(_template.copyWith(copies: _template.copies + 1))
            : null,
      ),
      _stepper(
        palette,
        'السواد',
        '${_template.density}',
        onMinus: _template.density > 0
            ? () => _set(_template.copyWith(density: _template.density - 1))
            : null,
        onPlus: _template.density < 15
            ? () => _set(_template.copyWith(density: _template.density + 1))
            : null,
      ),
      _stepper(
        palette,
        'السرعة',
        '${_template.speed} بوصة/ث',
        onMinus: _template.speed > 1
            ? () => _set(_template.copyWith(speed: _template.speed - 1))
            : null,
        onPlus: _template.speed < 6
            ? () => _set(_template.copyWith(speed: _template.speed + 1))
            : null,
      ),
      _stepper(
        palette,
        'عرض الشرطة',
        '${_template.narrow} نقطة',
        onMinus: _template.narrow > 2
            ? () => _set(_template.copyWith(narrow: _template.narrow - 1))
            : null,
        onPlus: _template.narrow < 4
            ? () => _set(_template.copyWith(narrow: _template.narrow + 1))
            : null,
      ),
    ]);
  }

  // -------------------------------------------------------------- templates

  Widget _templatesSection(Palette palette) {
    if (_saved.isEmpty) {
      return _card(palette, 'الليبلات المحفوظة', [
        Text('لسه مفيش ليبل محفوظ. ظبط اللي عايزه واضغط احفظ.',
            textAlign: TextAlign.end,
            style: TextStyle(fontSize: 12, color: palette.muted, height: 1.5)),
      ]);
    }
    return _card(palette, 'الليبلات المحفوظة', [
      for (final template in _saved)
        InkWell(
          onTap: () {
            setState(() {
              _template = template;
              _name.text = template.name;
              _open = null;
            });
            _draw();
          },
          borderRadius: BorderRadius.circular(Radii.field),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Row(
              children: [
                InkWell(
                  onTap: () => _delete(template.name),
                  child: Icon(Icons.delete_outline,
                      size: 18, color: palette.muted),
                ),
                const SizedBox(width: 10),
                if (_defaultName == template.name)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Icon(Icons.star_rounded,
                        size: 18, color: palette.accent),
                  )
                else
                  InkWell(
                    onTap: () => _setDefault(template.name),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Icon(Icons.star_outline_rounded,
                          size: 18, color: palette.muted),
                    ),
                  ),
                Expanded(
                  child: Text(
                    template.name,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: template.name == _template.name
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: palette.ink,
                    ),
                  ),
                ),
                Text(
                  '\u2066${template.widthMm} × ${template.heightMm}\u2069 مم · '
                  '${kLines.of(template.fields.where((f) => f.visible).length)}',
                  style: TextStyle(fontSize: 11, color: palette.muted),
                ),
              ],
            ),
          ),
        ),
    ]);
  }

  // ----------------------------------------------------------------- pieces

  Widget _card(Palette palette, String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.field),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              textAlign: TextAlign.end,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: palette.muted)),
          const SizedBox(height: 4),
          ...children,
        ],
      ),
    );
  }

  Widget _stepper(Palette palette, String title, String value,
      {VoidCallback? onMinus, VoidCallback? onPlus}) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: palette.ink)),
          ),
          const SizedBox(width: 8),
          // The three pieces of a stepper read left to right in every
          // language, so the minus stays on the left of the number.
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _round(palette, Icons.remove, onMinus),
                Container(
                  constraints: const BoxConstraints(minWidth: 72),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  alignment: Alignment.center,
                  child: Text(value,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                ),
                _round(palette, Icons.add, onPlus),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// A row of choices, one on: the same chip he already knows from the filter.
  /// What the composite bar really carries on the paper in front of him, and
  /// what to do when it carries nothing: he should not have to guess why a bar
  /// is missing from a label.
  Widget _compositeNote(Palette palette, LabelField field) {
    final room = (_template.widthMm * 8).round() -
        LabelTemplate.marginFor(_template.widthMm) * 2;
    final full = _values.forField(field);
    final carried = _values.barPayload(field, room: room);
    final String note;
    final bool bad;
    if (carried.isEmpty) {
      bad = true;
      note = full.isEmpty
          ? 'البار ده محتاج كود أرقام وسعر. الكود اللي على اللازقة مش أرقام، '
              'فالبار مش هيتطبع — سيب «باركود الصنف».'
          : 'الكود والسعر والصلاحية مش داخلين في ${_template.widthMm} مم '
              'على بعض. سيب «كود الصنف» بدل «الكل في البار» عشان البار يطلع.';
    } else if (carried != full) {
      bad = false;
      note = 'البار شايل الكود والسعر بس: مفيش مكان للصلاحية على المقاس ده. '
          'أول رقم في البار بيقول للكاسة: 1 يعني كود وسعر وصلاحية، 2 يعني كود وسعر.';
    } else {
      bad = false;
      note = 'البار شايل الكل — الكود والسعر والصلاحية — وأول رقم 1 بيقول '
          'للكاسة إيه اللي جاي.';
    }
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (carried.isNotEmpty)
            Text('اللي البار بيشيله: $carried',
                textAlign: TextAlign.end,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: palette.ink)),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(note,
                textAlign: TextAlign.end,
                style: TextStyle(
                    fontSize: 11,
                    color: bad ? palette.onHot : palette.muted,
                    height: 1.4)),
          ),
        ],
      ),
    );
  }

  Widget _chipsRow(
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

  final Map<String, TextEditingController> _barcodeControllers = {};

  TextEditingController _barcodeText(String value) =>
      _barcodeControllers.putIfAbsent(
          'barcode', () => TextEditingController(text: value));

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
        child: Icon(icon,
            size: 16, color: live ? palette.accent : palette.line),
      ),
    );
  }
}

/// The label itself on the screen: the same packed rows the job carries, drawn
/// as runs of ink so a 304 × 200 label costs a few thousand rectangles and not
/// sixty thousand.
class _LabelPainter extends CustomPainter {
  const _LabelPainter(this.label);

  final LabelBitmap label;

  @override
  void paint(Canvas canvas, Size size) {
    if (!size.width.isFinite || !size.height.isFinite) return;
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xFFFFFFFF));
    final scale =
        math.min(size.width / label.width, size.height / label.height);
    final ink = Paint()..color = const Color(0xFF000000);
    final rows = label.rows;
    final rowBytes = label.rowBytes;
    for (var y = 0; y < label.height; y++) {
      var x = 0;
      while (x < label.width) {
        while (x < label.width &&
            rows[y * rowBytes + (x >> 3)] & (0x80 >> (x & 7)) == 0) {
          x++;
        }
        if (x >= label.width) break;
        final start = x;
        while (x < label.width &&
            rows[y * rowBytes + (x >> 3)] & (0x80 >> (x & 7)) != 0) {
          x++;
        }
        canvas.drawRect(
          Rect.fromLTWH(start * scale, y * scale, (x - start) * scale,
              scale + 0.6),
          ink,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LabelPainter old) => !identical(old.label, label);
}

const kLines = Counted(one: 'سطر', two: 'سطرين', many: 'سطور');
