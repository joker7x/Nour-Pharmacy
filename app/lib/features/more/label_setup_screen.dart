import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/label_design.dart';
import '../../data/label_printer.dart';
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
  bool _printing = false;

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
    // The page has no save button: what he sets is what is saved.
    _save(quiet: true);
  }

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
      // One sticker per job, at its own size: the page the design file
      // describes is not the paper the printer feeds, and printing against it
      // is what made every copy drift further down the roll.
      gapMm: 2,
      perPage: 1,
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

  Future<void> _testPrint() async {
    setState(() => _printing = true);
    final result = await const LabelPrinter().printTestLabel(
      store: ref.read(storeProvider),
      pharmacy: _shop,
      template: _template,
    );
    if (!mounted) return;
    setState(() => _printing = false);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(result.ok
            ? 'اتبعت للطابعة — شوف الليبل'
            : (result.message ?? 'مفيش رد من الطابعة')),
      ));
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
                    : Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: _preview(palette)),
                            const SizedBox(height: 10),
                            _template.design == null
                                ? _card(palette)
                                : _designCard(palette),
                            const SizedBox(height: 10),

                          ],
                        ),
                      ),
              ),
              _buttons(palette),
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
            Expanded(
              child: Container(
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
            ),
            const SizedBox(height: 6),
            Text(_importNote ?? 'ده اللي بيطلع من الطابعة بالظبط',
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 11.5, color: palette.muted)),
            for (final warning in _importWarnings)
              Text(warning,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 11.5, color: palette.warn)),
          ],
        ),
      );

  /// What the sticker is, in four short lines, so the screen says what it does
  /// instead of leaving a hole above the button.
  Widget _card(Palette palette) => Container(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: palette.line),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 2),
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
                  labelText: 'اسم الصيدلية',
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
              'عرض الليبل',
              '${_template.widthMm} مم',
              onMinus: _template.widthMm > 20
                  ? () => _change(_template.copyWith(widthMm: _template.widthMm - 1))
                  : null,
              onPlus: _template.widthMm < 80
                  ? () => _change(_template.copyWith(widthMm: _template.widthMm + 1))
                  : null,
            ),
            _stepper(
              palette,
              'طول الليبل',
              _mm(_template.heightMm),
              onMinus: _template.heightMm > 8
                  ? () => _change(
                      _template.copyWith(heightMm: _template.heightMm - 0.5))
                  : null,
              onPlus: _template.heightMm < 60
                  ? () => _change(
                      _template.copyWith(heightMm: _template.heightMm + 0.5))
                  : null,
            ),
            _stepper(
              palette,
              'الفراغ بين الليبلين',
              '${_template.gapMm} مم',
              onMinus: _template.gapMm > 0
                  ? () => _change(_template.copyWith(gapMm: _template.gapMm - 1))
                  : null,
              onPlus: _template.gapMm < 10
                  ? () => _change(_template.copyWith(gapMm: _template.gapMm + 1))
                  : null,
            ),
            _stepper(
              palette,
              'السواد',
              '${_template.density}',
              onMinus: _template.density > 0
                  ? () => _change(_template.copyWith(density: _template.density - 1))
                  : null,
              onPlus: _template.density < 15
                  ? () => _change(_template.copyWith(density: _template.density + 1))
                  : null,
            ),
            _stepper(
              palette,
              'السرعة',
              '${_template.speed}',
              onMinus: _template.speed > 1
                  ? () => _change(_template.copyWith(speed: _template.speed - 1))
                  : null,
              onPlus: _template.speed < 6
                  ? () => _change(_template.copyWith(speed: _template.speed + 1))
                  : null,
            ),
          ],
        ),
      );

  static String _mm(double value) {
    final text = value.toStringAsFixed(1);
    return '${text.replaceAll(RegExp(r'\.0$'), '')} مم';
  }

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

  /// Two taps that matter: a sticker out of the printer now, and his own
  /// design file in. Everything else on the page saves itself as he sets it.
  Widget _buttons(Palette palette) => Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        decoration: BoxDecoration(
          color: palette.app,
          border: Border(top: BorderSide(color: palette.line)),
        ),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _printing ? null : _testPrint,
                icon: Icon(Icons.print_outlined, size: 18, color: palette.ink),
                label: Text(_printing ? 'بيطبع...' : 'اطبع ليبل تجربة',
                    style: TextStyle(fontSize: 13.5, color: palette.ink)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: palette.line),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Radii.field)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: _importDesign,
                icon: const Icon(Icons.upload_file, size: 18),
                label: const Text('استيراد قالب',
                    style: TextStyle(fontSize: 13.5)),
                style: FilledButton.styleFrom(
                  backgroundColor: palette.accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Radii.field)),
                ),
              ),
            ),
          ],
        ),
      );
}
