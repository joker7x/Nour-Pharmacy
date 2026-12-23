import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/label_design.dart';
import '../../data/label_png.dart';
import '../../data/label_render.dart';
import '../../data/label_template.dart';
import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/swipe_back.dart';

/// The one screen that changes the sticker for every item at once.
///
/// Four numbers and a switch, a picture of the real sticker, and one save that
/// applies to everything. No per-item editing and no second place to change
/// the same thing: what he saves here is what every label prints.
class LabelSetupScreen extends ConsumerStatefulWidget {
  const LabelSetupScreen({super.key});

  @override
  ConsumerState<LabelSetupScreen> createState() => _LabelSetupScreenState();
}

class _LabelSetupScreenState extends ConsumerState<LabelSetupScreen> {
  LabelTemplate _template = LabelTemplate.shipped;
  String _shop = 'صيدلية النور';
  List<LabelTemplate> _saved = const [];
  Uint8List? _picture;
  int _draws = 0;
  bool _loading = true;

  /// What the last import read, in one line, and anything it could not draw.
  String? _importNote;
  List<String> _importWarnings = const [];
  final TextEditingController _shopName = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _shopName.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final store = ref.read(storeProvider);
    final settings = await store.appSettings();
    final saved = LabelTemplate.decodeAll(settings['label.templates'] ?? '');
    final wanted = settings['label.default'] ?? '';
    final chosen = saved.where((t) => t.name == wanted).toList();
    final shop = (settings['label.pharmacy'] ?? '').trim();
    if (!mounted) return;
    setState(() {
      _saved = saved;
      _template = chosen.isNotEmpty
          ? chosen.first
          : (saved.isNotEmpty ? saved.first : LabelTemplate.shipped);
      _shop = shop.isEmpty ? LabelTemplate.defaultPharmacyName : shop;
      _shopName.text = _shop;
      _loading = false;
    });
    await _draw();
  }

  LabelField get _nameField => _template.fields.firstWhere(
      (f) => f.kind == LabelFieldKind.itemName,
      orElse: () => const LabelField(
          kind: LabelFieldKind.itemName, fontSize: 27));

  LabelField get _barField => _template.fields.firstWhere(
      (f) => f.kind == LabelFieldKind.barcode,
      orElse: () => const LabelField(
          kind: LabelFieldKind.barcode, height: 45, quietZone: 6));

  Future<void> _draw() async {
    final ticket = ++_draws;
    // The picture is the printed page, not one sticker: two stickers on a
    // 38 x 25 page, which is what the printer feeds.
    final label = await renderPage(
      _template,
      [
        LabelValues(
          pharmacy: _shop,
          itemName: 'ABIMOL 500MG 20TAB',
          price: '87.50 جم',
          code: '6224000437435',
          barcode: '6224000437435',
          expiry: '06/2028',
        ),
        LabelValues(
          pharmacy: _shop,
          itemName: 'BRONCHOPHANE 125ML SYP',
          price: '42.00 جم',
          code: '6224008407430',
          barcode: '6224008407430',
          expiry: '11/2027',
        ),
      ],
      drawBars: true,
    );
    final png = await dotsToPng(label);
    if (!mounted || ticket != _draws) return;
    setState(() => _picture = png);
  }

  void _change(LabelTemplate next) {
    setState(() => _template = next);
    _draw();
  }

  void _setField(LabelField field) {
    _change(_template.copyWith(fields: [
      for (final f in _template.fields)
        if (f.kind == field.kind) field else f,
    ]));
  }

  /// Takes a label design straight from his own program: the file he exports
  /// on the desktop, opened on the phone, and printed exactly as it is drawn.
  /// No questions and no wizard — whatever the file says is what prints.
  Future<void> _importDesign() async {
    // No type filter at all. Android filters by MIME type, and a `.fld` file
    // has none registered, so asking for that extension makes the system grey
    // the file out or hide it: the picker opens and his own design is not
    // there to tap. Any file is allowed in, and what it is gets decided after
    // it is read.
    final file = await openFile();
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final design = LabelDesign.fromBytes(bytes, fileName: file.name);
    if (!mounted) return;
    if (design == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('الملف «${file.name}» مش قالب ليبل من فارما فلاي — '
              'القالب بيبدأ بسطر فيه أرقام بينها :=:')));
      return;
    }
    final template = LabelTemplate(
      name: design.name.isEmpty ? 'ليبل مستورد' : design.name,
      widthMm: design.widthMm,
      heightMm: design.heightMm,
      gapMm: 0,
      perPage: design.perPage,
      autoFit: false,
      design: design,
      fields: design.asFields(),
    );
    final notes = <String>[
      if (design.unknownTypes.isNotEmpty)
        'عناصر مش مفهومة (${design.unknownTypes.join('، ')}) — مش هتتطبع',
      if (!design.hasBarcode) 'القالب مفيهوش باركود',
    ];
    setState(() {
      _template = template;
      _importWarnings = notes;
      _importNote = '${design.name.isEmpty ? 'قالب مستورد' : design.name} — '
          'ليبل ${_cm(design.widthCm)} × ${_cm(design.heightCm)} سم، '
          'صفحة ${_cm(design.pageWidthCm)} × ${_cm(design.pageHeightCm)} سم '
          'فيها ${design.perPage}، ${design.elements.length} عناصر';
    });
    await _draw();
    await _save(quiet: true);
  }

  static String _cm(double value) {
    final text = value.toStringAsFixed(2);
    return text.replaceAll(RegExp(r'\.?0+$'), '');
  }

  Future<void> _save({bool quiet = false}) async {
    final name = _template.name;
    final list = [..._saved.where((t) => t.name != name), _template];
    final store = ref.read(storeProvider);
    await store.setAppSetting('label.templates', LabelTemplate.encodeAll(list));
    await store.setAppSetting('label.default', name);
    final shopName = _shop.trim();
    await store.setAppSetting('label.pharmacy',
        shopName.isEmpty ? LabelTemplate.defaultPharmacyName : shopName);
    if (!mounted) return;
    setState(() {
      _saved = list;
    });
    if (quiet) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('اتحفظ — وهيتطبق على كل الأصناف')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return SwipeBack(
      child: Scaffold(
        backgroundColor: palette.app,
        body: SafeArea(
          child: Column(
            children: [
              _top(palette),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _importBar(palette),
                            const SizedBox(height: 10),
                            _preview(palette),
                            const SizedBox(height: 10),
                            _template.design == null
                                ? _card(palette)
                                : _designCard(palette),
                            const SizedBox(height: 10),
                            _facts(palette),
                            TextButton(
                              onPressed: () => context.push('/label-full'),
                              child: Text('تحكم كامل في الليبل',
                                  style: TextStyle(
                                      fontSize: 13, color: palette.muted)),
                            ),
                          ],
                        ),
                      ),
              ),
              _saveBar(palette),
            ],
          ),
        ),
      ),
    );
  }

  Widget _top(Palette palette) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Row(
          children: [
            IconButton(
              onPressed: () => context.pop(),
              icon: Icon(Icons.arrow_forward, color: palette.ink),
            ),
            const Spacer(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('ظبط الليبل',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: palette.ink)),
                Text('بيتطبق على كل الأصناف',
                    style: TextStyle(fontSize: 12, color: palette.muted)),
              ],
            ),
          ],
        ),
      );

  /// The one door the design comes in through.
  Widget _importBar(Palette palette) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: _importDesign,
            icon: Icon(Icons.upload_file, size: 18, color: palette.accent),
            label: const Text('استيراد قالب من فارما فلاي (.fld)'),
            style: OutlinedButton.styleFrom(
              foregroundColor: palette.ink,
              side: BorderSide(color: palette.line),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.field)),
            ),
          ),
          if (_importNote != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(_importNote!,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 11.5, color: palette.muted)),
            ),
          for (final warning in _importWarnings)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(warning,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 11.5, color: palette.warn)),
            ),
        ],
      );

  /// What an imported design prints, in the file's own numbers. The manual
  /// steppers are not shown here on purpose: they would change a template that
  /// is no longer the one being drawn.
  Widget _designCard(Palette palette) {
    final design = _template.design!;
    final rows = <(IconData, String)>[
      (Icons.straighten,
          'ليبل ${_cm(design.widthCm)} × ${_cm(design.heightCm)} سم، '
              'صفحة ${_cm(design.pageWidthCm)} × ${_cm(design.pageHeightCm)} سم، '
              '${design.perPage} في الصفحة'),
      (Icons.format_list_numbered,
          '${design.elements.length} عناصر من ملفه، مكان كل واحد زي ما هو مكتوب'),
      (Icons.qr_code_2, 'البار بعرضه الطبيعي في نص المسافة بين السعر والصلاحية'),
      (Icons.restart_alt, 'ترجع للتحكم اليدوي في الليبل'),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        children: [
          for (final (icon, text) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Icon(icon, size: 17, color: palette.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(text,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                            fontSize: 12.5, height: 1.35, color: palette.ink)),
                  ),
                ],
              ),
            ),
          TextButton(
            onPressed: () {
              setState(() {
                _template = LabelTemplate.shipped;
                _importNote = null;
                _importWarnings = const [];
              });
              _draw();
            },
            child: Text('امسح القالب وارجع لليبل اليدوي',
                style: TextStyle(fontSize: 12.5, color: palette.muted)),
          ),
        ],
      ),
    );
  }

  Widget _preview(Palette palette) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: palette.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 170,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: palette.ink,
                borderRadius: BorderRadius.circular(Radii.field),
              ),
              child: _picture == null
                  ? const Center(child: CircularProgressIndicator())
                  : Image.memory(_picture!, fit: BoxFit.contain,
                      filterQuality: FilterQuality.none),
            ),
            const SizedBox(height: 6),
            Text('ده اللي بيطلع من الطابعة بالظبط',
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 11.5, color: palette.muted)),
          ],
        ),
      );

  /// What the sticker is, in four short lines, so the screen says what it does
  /// instead of leaving a hole above the button.
  Widget _facts(Palette palette) {
    final rows = <(IconData, String)>[
      (Icons.straighten, 'ليبل واحد 38 × 12.5 مم في كل طبعة، على طول عرض الرول'),
      (Icons.qr_code_2,
          'البار في نص الليبل بمسافة بيضا على جنبينه، وبيتقص لوحده لو الكود طويل'),
      (Icons.numbers,
          _barField.showText ? 'الأرقام تحت البار بتتطبع' : 'من غير أرقام تحت البار'),
      (Icons.playlist_add,
          'السعر فوق على اليمين، والصلاحية تحت على اليمين، والبار بينهم'),
      (Icons.check_circle_outline, 'أي حفظ هنا بيتطبق على كل الأصناف'),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        children: [
          for (final (icon, text) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Icon(icon, size: 17, color: palette.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(text,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                            fontSize: 12.5, height: 1.35, color: palette.ink)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _card(Palette palette) => Container(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: palette.line),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: TextField(
                controller: _shopName,
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 14, color: palette.ink),
                onChanged: (value) {
                  setState(() => _shop = value);
                  _draw();
                },
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'اسم الصيدلية على الليبل',
                  labelStyle: TextStyle(fontSize: 12.5, color: palette.muted),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
            _stepper(
              palette,
              'حجم اسم الصنف',
              '${_nameField.fontSize.round()}',
              onMinus: _nameField.fontSize > 14
                  ? () => _setField(
                      _nameField.copyWith(fontSize: _nameField.fontSize - 2))
                  : null,
              onPlus: _nameField.fontSize < 40
                  ? () => _setField(
                      _nameField.copyWith(fontSize: _nameField.fontSize + 2))
                  : null,
            ),
            _stepper(
              palette,
              'طول البار',
              '${_barField.height.round()} نقطة',
              onMinus: _barField.height > 16
                  ? () => _setField(
                      _barField.copyWith(height: _barField.height - 4))
                  : null,
              onPlus: _barField.height < 70
                  ? () => _setField(
                      _barField.copyWith(height: _barField.height + 4))
                  : null,
            ),
            _stepper(
              palette,
              'تخانة خطوط البار',
              '${_template.narrow}',
              onMinus: _template.narrow > 2
                  ? () => _change(_template.copyWith(narrow: _template.narrow - 1))
                  : null,
              onPlus: _template.narrow < 4
                  ? () => _change(_template.copyWith(narrow: _template.narrow + 1))
                  : null,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  // Pinned to left-to-right: an Arabic layout mirrors a
                  // switch, so ON drew the thumb on the left and read as OFF.
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Switch(
                      value: _barField.showText,
                      onChanged: (on) =>
                          _setField(_barField.copyWith(showText: on)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('الأرقام تحت البار',
                        textAlign: TextAlign.end,
                        style: TextStyle(fontSize: 13.5, color: palette.ink)),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _stepper(Palette palette, String title, String value,
          {VoidCallback? onMinus, VoidCallback? onPlus}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            _round(palette, Icons.remove, onMinus),
            SizedBox(
              width: 74,
              child: Text(value,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: palette.ink)),
            ),
            _round(palette, Icons.add, onPlus),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 13.5, color: palette.ink)),
            ),
          ],
        ),
      );

  Widget _round(Palette palette, IconData icon, VoidCallback? onTap) => SizedBox(
        width: 38,
        height: 38,
        child: IconButton(
          padding: EdgeInsets.zero,
          onPressed: onTap,
          icon: Icon(icon,
              size: 18,
              color: onTap == null ? palette.muted : palette.accent),
          style: IconButton.styleFrom(
            shape: CircleBorder(side: BorderSide(color: palette.line)),
          ),
        ),
      );

  Widget _saveBar(Palette palette) => Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        decoration: BoxDecoration(
          color: palette.app,
          border: Border(top: BorderSide(color: palette.line)),
        ),
        child: SizedBox(
          height: Sizes.button,
          child: FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(
              backgroundColor: palette.accent,
              foregroundColor: palette.onAccent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.button)),
            ),
            child: const Text('احفظ وطبّق على كل الأصناف',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ),
        ),
      );
}
