import '../../data/error_text.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/doc_barcode.dart';
import '../../data/label_design.dart';
import '../../data/label_png.dart';
import '../../data/arabic_counts.dart';
import '../../data/backup_files.dart';
import '../../data/label_printer.dart';
import '../../data/label_render.dart';
import '../../data/label_template.dart';
import '../../data/print_log.dart';
import '../../data/printer_usb.dart';
import '../../data/providers.dart';
import '../../data/revision.dart';
import '../../theme/tokens.dart';
import '../../widgets/states.dart';
import '../../widgets/notice.dart';
import '../../widgets/swipe_back.dart';
import 'add_field_sheet.dart';
import 'sticker_drag_layer.dart';

/// One page for the sticker: his design, its elements under his finger, the
/// paper the printer feeds, and a real item out of the catalog to print.
class LabelSetupScreen extends ConsumerStatefulWidget {
  const LabelSetupScreen({super.key});

  @override
  ConsumerState<LabelSetupScreen> createState() => _LabelSetupScreenState();
}

class _LabelSetupScreenState extends ConsumerState<LabelSetupScreen> {
  /// The last thing this screen could not do with a file or a code. It stays
  /// under the header until he dismisses it.
  String? _notice;

  LabelTemplate _template = LabelTemplate.shipped;
  String _shop = 'الصيدلية';
  List<LabelTemplate> _saved = const [];
  Uint8List? _picture;
  int _draws = 0;
  bool _loading = true;
  bool _printing = false;
  int _copies = 1;
  Item? _item;
  int _picked = -1;

  /// Where each field of his own template was drawn, in the label's dots, and
  /// which one he has picked. The handles sit on these boxes, so the field he
  /// taps is the field that moves.
  List<Rect> _boxes = const <Rect>[];
  int _pickedField = -1;
  List<String> _importWarnings = const [];
  List<UsbDeviceInfo> _devices = const [];
  List<PrintEntry> _log = const [];
  int _rotation = 0;
  bool _sending = false;
  String? _outcome;
  final TextEditingController _shopName = TextEditingController();

  /// A date he types here goes on this sticker only: it never overwrites the
  /// item's own expiry, which the purchases set.
  final TextEditingController _expiry = TextEditingController();
  final TextEditingController _docCustom = TextEditingController();
  DocBarcode _doc = const DocBarcode();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  /// What went right, said in the page: the sticker sheet is long and a bar at
  /// the bottom would cover the very buttons he is pressing.
  final NoticeController _line = NoticeController();

  @override
  void dispose() {
    _line.dispose();
    _shopName.dispose();
    _expiry.dispose();
    _docCustom.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final store = ref.read(storeProvider);
    final settings = await store.appSettings();
    final saved = LabelTemplate.decodeAll(settings['label.templates'] ?? '');
    final wanted = settings['label.default'] ?? '';
    final chosen = saved.where((t) => t.name == wanted).toList();
    // The name the sticker will actually print: the one typed on this screen,
    // and when that is empty the shop's own name from الإعدادات — the same
    // fallback the printer uses. The field used to show empty while the paper
    // carried a name, and the preview drew a sticker with no pharmacy on it.
    final typed = (settings['label.pharmacy'] ?? '').trim();
    final fallback = (settings['shop_name'] ?? '').trim();
    // A demo name is not a shop name: it is never printed, and never shown
    // as if it were his.
    final shop = typed.isNotEmpty && !kSampleLabelNames.contains(typed)
        ? typed
        : (kSampleLabelNames.contains(fallback) ? '' : fallback);
    if (!mounted) return;
    setState(() {
      _saved = saved;
      _template = chosen.isNotEmpty
          ? chosen.first
          : (saved.isNotEmpty ? saved.first : LabelTemplate.shipped);
      // A shop that saved the label screen before this was fixed has the old
      // sample name stored. It reads as empty so it stops printing.
      _shop = kSampleLabelNames.contains(shop.trim()) ? '' : shop;
      _shopName.text = _shop;
      _loading = false;
    });
    await _draw();
    await _loadPrinter();
  }

  /// The printer as the phone sees it, and the last few things it printed.
  Future<void> _loadPrinter() async {
    final store = ref.read(storeProvider);
    final devices = await const LabelPrinter().attached();
    final log = await PrintLog(store).read();
    final settings = await store.appSettings();
    if (!mounted) return;
    setState(() {
      _devices = devices;
      _log = log.take(5).toList();
      _rotation = int.tryParse(settings['printer.rotation'] ?? '') ?? 0;
      _doc = DocBarcode.decode(settings['barcode.receipt']);
    });
  }

  LabelValues get _values => LabelValues(
        pharmacy: _shop,
        itemName: _item?.name ?? 'اسم الصنف',
        price: _item == null ? '135.00 جم' : '${_item!.salesPrice.grouped} جم',
        code: _item?.itemCode ?? '6224000437435',
        barcode: _item == null || _item!.barcodes.isEmpty
            ? '6224000437435'
            : _item!.barcodes.first,
        expiry: _item?.expiryDate ?? '09/2029',
      );

  Future<void> _draw() async {
    final ticket = ++_draws;
    final label = await renderPage(_template, [_values], drawBars: true);
    final png = await dotsToPng(label);
    if (!mounted || ticket != _draws) return;
    setState(() {
      _picture = png;
      _boxes = label.boxes;
    });
  }

  void _change(LabelTemplate next) {
    setState(() => _template = next);
    _draw();
    _save(quiet: true);
  }

  /// The layer hands back the dot he dragged to; the field keeps it and the
  /// sticker is drawn again from the same numbers the printer gets.
  void _applyFieldMove(int index, int x, int y) {
    if (index < 0 || index >= _template.fields.length) return;
    final fields = [..._template.fields];
    fields[index] = fields[index].copyWith(x: x, y: y);
    _change(_template.copyWith(fields: fields));
  }

  /// The fields as a list, so a sticker with overlapping lines can still be
  /// edited without hitting the one underneath.
  Widget _fieldChooser(Palette palette) {
    final fields = _template.fields;
    if (_template.design != null) return const SizedBox.shrink();
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        reverse: true,
        itemCount: fields.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final field = fields[index];
          if (!field.visible) return const SizedBox.shrink();
          final picked = index == _pickedField;
          return GestureDetector(
            onTap: () => setState(() => _pickedField = picked ? -1 : index),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: picked ? palette.accent : palette.surface,
                borderRadius: BorderRadius.circular(Radii.field),
                border:
                    Border.all(color: picked ? palette.accent : palette.line),
              ),
              child: Text(_fieldName(field.kind),
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: picked ? FontWeight.w700 : FontWeight.w600,
                      color: picked ? palette.onHot : palette.ink)),
            ),
          );
        },
      ),
    );
  }

  /// «أضف حقل»: pick what to put on the sticker, then it lands on the paper
  /// and he drags it where he wants it.
  Future<void> _addField() async {
    final choice = await showModalBottomSheet<AddFieldChoice>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      builder: (_) => AddFieldSheet(itemExpiry: _item?.expiryDate ?? ''),
    );
    if (choice == null || !mounted) return;
    var text = '';
    if (choice == AddFieldChoice.date || choice == AddFieldChoice.freeText) {
      final typed = await _askFieldText(
        choice == AddFieldChoice.date ? 'التاريخ' : 'اكتب السطر',
        choice == AddFieldChoice.date ? (_item?.expiryDate ?? '') : '',
      );
      if (typed == null || typed.isEmpty) return;
      text = typed;
    }
    if (!mounted) return;
    // Placed a little lower for each field he adds, so two never land on top
    // of each other and each one can be grabbed straight away.
    // A place on the sticker that is not already taken: the bottom edge
    // first, stepping up, using the boxes the last render reported. He drags
    // it from there, but it should not land on top of his own name first.
    final dotsHigh = (_template.heightMm * 8).round();
    final dotsWide = (_template.widthMm * 8).round();
    final taken = [
      for (final box in _boxes)
        if (!box.isEmpty) box,
    ];
    var y = dotsHigh - 20;
    while (y > 2 && taken.any((box) => box.top < y + 16 && box.bottom > y)) {
      y -= 8;
    }
    final free = y > 2;
    final placeY = (free ? y : 4 + (_template.fields.length % 4) * 10)
        .clamp(0, dotsHigh - 12);
    final placeX = free ? 8 : (dotsWide * 0.45).round();
    final field =
        fieldForChoice(choice, text: text, x: placeX, y: placeY.toInt());
    _change(_template.copyWith(fields: [..._template.fields, field]));
    setState(() => _pickedField = _template.fields.length - 1);
  }

  Future<String?> _askFieldText(String title, String current) async {
    final field = TextEditingController(text: current);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kPalette.surface,
        title: Text(title,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: TextField(
          controller: field,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'اكتب هنا'),
          onSubmitted: (v) => Navigator.of(dialogContext).pop(v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('رجوع'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(field.text.trim()),
            child: const Text('تمام'),
          ),
        ],
      ),
    );
    field.dispose();
    return value;
  }

  String _fieldName(LabelFieldKind kind) => switch (kind) {
        LabelFieldKind.pharmacy => 'اسم الصيدلية',
        LabelFieldKind.itemName => 'اسم الصنف',
        LabelFieldKind.price => 'السعر',
        LabelFieldKind.expiry => 'الصلاحية',
        LabelFieldKind.barcode => 'الباركود',
        LabelFieldKind.code => 'كود الصنف',
        LabelFieldKind.batch => 'التشغيلة',
        LabelFieldKind.freeText => 'سطر',
      };

  /// One element moved or resized: its own numbers change and the sticker is
  /// drawn again from them. Dragging and typing are two views of one value.
  void _editElement(int index, {double? dxCm, double? dyCm, double? sizePt}) {
    final design = _template.design;
    if (design == null) return;
    final elements = [...design.elements];
    final element = elements[index];
    var x = element.xCm + (dxCm ?? 0);
    var y = element.yCm + (dyCm ?? 0);
    x = x.clamp(0.0, design.widthCm - 0.05);
    y = y.clamp(0.0, design.heightCm - 0.05);
    elements[index] = element.copyWith(xCm: x, yCm: y, sizePt: sizePt);
    final next = design.copyWith(elements: elements);
    _change(_template.copyWith(design: next, fields: next.asFields()));
  }

  Future<void> _importDesign() async {
    // No type filter: Android has no MIME type for .fld, so an extension list
    // hides his own design from the picker.
    final file = await openFile();
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final design = LabelDesign.fromBytes(bytes, fileName: file.name);
    if (!mounted) return;
    if (design == null) {
      setState(() =>
          _notice = 'الملف «${file.name}» مش قالب ليبل من فارما فلاي');
      return;
    }
    final template = LabelTemplate(
      name: design.name.isEmpty ? 'ليبل مستورد' : design.name,
      widthMm: design.widthMm,
      heightMm: design.heightMm,
      // The paper comes out of the file, not out of his head: the page it
      // describes holds two labels, so the gap is what the cell leaves over.
      gapMm: design.derivedGapMm,
      perPage: 1,
      autoFit: false,
      density: _template.density,
      speed: _template.speed,
      design: design,
      fields: design.asFields(),
    );
    setState(() {
      _template = template;
      _picked = -1;
      _importWarnings = [
        if (design.unknownTypes.isNotEmpty)
          'عناصر مش مفهومة (${design.unknownTypes.join('، ')}) — مش هتتطبع',
      ];
    });
    await _draw();
    await _save(quiet: true);
  }

  /// Writes the design back out as the file his own program reads, so what he
  /// tuned here can leave the app.
  Future<void> _exportDesign() async {
    final design = _template.design;
    if (design == null) {
      setState(() => _notice =
          'مفيش قالب مستورد تصدّره — استورد ملف فارما فلاي الأول');
      return;
    }
    final name = '${design.name.isEmpty ? 'label' : design.name}.fld';
    final mode = (await ref.read(storeProvider).appSettings())[kLabelExportKey] ??
        kLabelExportShare;
    try {
      if (mode == kLabelExportFolder) {
        // The folder picker stays for the times he wants the file to sit
        // somewhere he chooses, and it is never the default.
        final dir = await getDirectoryPath(confirmButtonText: 'احفظ هنا');
        if (dir == null) return;
        await File('$dir/$name')
            .writeAsBytes(utf8.encode(design.toFld()), flush: true);
        if (!mounted) return;
        _line.say('اتصدّر: $name');
        return;
      }
      // «أبعتها على شكل ملف لأي حد» is one tap: the file is written into the
      // app's own cache and handed straight to Android's share sheet, so
      // WhatsApp, Drive or a colleague gets it with no folder to pick.
      final dir = await getTemporaryDirectory();
      final path = '$dir/$name';
      await File(path).writeAsBytes(utf8.encode(design.toFld()), flush: true);
      await BackupFiles.share(path, title: name, mime: 'application/octet-stream');
      if (!mounted) return;
      _line.say('اتصدّر: $name');
    } catch (error) {
      if (!mounted) return;
      setState(() => _notice = 'مقدرتش أصدّر — ${plainError(error)}');
    }
  }

  Future<void> _save({bool quiet = false}) async {
    final name = _template.name;
    final list = [..._saved.where((t) => t.name != name), _template];
    final store = ref.read(storeProvider);
    await store.setAppSetting('label.templates', LabelTemplate.encodeAll(list));
    await store.setAppSetting('label.default', name);
    // Empty stays empty: the sticker then prints the shop name from
    // الإعدادات, and nothing at all if that is empty too.
    await store.setAppSetting('label.pharmacy', _shop.trim());
    // Home and المزيد fall back to this name when the shop has none, so a
    // change here has to reach their headers too.
    ref.read(headerRevisionProvider).bump();
    if (!mounted) return;
    setState(() => _saved = list);
    if (quiet) return;
    _line.say('اتحفظ — وهيتطبق على كل الأصناف');
  }

  Future<void> _pickItem() async {
    final chosen = await showModalBottomSheet<Item>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.app,
      builder: (_) => _ItemPicker(store: ref.read(storeProvider)),
    );
    if (chosen == null || !mounted) return;
    setState(() => _item = chosen);
    await _draw();
  }

  /// A label with no bars is not a label, and he will not be sent to another
  /// screen to fix a code so he can come back. A code starting with 2 is an
  /// EAN-13 reserved for use inside the shop, so it can never collide with a
  /// real product code.
  static String internalCode(int id) {
    final body = '2${id.toString().padLeft(11, '0')}';
    var sum = 0;
    for (var i = 0; i < 12; i++) {
      final digit = body.codeUnitAt(i) - 48;
      sum += i.isEven ? digit : digit * 3;
    }
    final check = (10 - sum % 10) % 10;
    return '$body$check';
  }

  /// A code is only saved when the item has none at all, only on his tap, and
  /// only after the shop's own catalog has been asked whether that number is
  /// free. A leading 2 puts a code in the range reserved for in-shop use; it
  /// does not make it unique, so the number is checked, and checked again
  /// with a different one, until it is free.
  Future<void> _makeCode() async {
    final item = _item;
    if (item == null || _itemHasCode) return;
    final store = ref.read(storeProvider);
    String? free;
    for (var salt = 0; salt < 40; salt++) {
      final candidate = internalCode(item.id + salt * 100003);
      final taken = await store.itemByCode(candidate);
      final onThisItem = item.barcodes.any((b) => b.trim() == candidate);
      if (taken == null && !onThisItem) {
        free = candidate;
        break;
      }
    }
    if (free == null) {
      if (!mounted) return;
      setState(() => _notice = 'مقدرتش ألاقي كود فاضي للصنف ده — جرّب تاني');
      return;
    }
    // Only the code changes; every other field of the item is carried over
    // exactly as it was.
    final fresh = await store.itemById(item.id) ?? item;
    await store.upsertItem(fresh.copyWith(itemCode: free));
    if (!mounted) return;
    setState(() => _item = fresh.copyWith(itemCode: free));
    await _draw();
    if (!mounted) return;
    _line.say('اتعمل كود للصنف: $free — واتحفظ في الصنف');
  }

  bool get _itemHasCode {
    final item = _item;
    if (item == null) return false;
    return RegExp(r'^[0-9]{6,}$').hasMatch(item.itemCode.trim()) ||
        item.barcodes.any((b) => RegExp(r'^[0-9]{6,}$').hasMatch(b.trim()));
  }

  Future<void> _print() async {
    final item = _item;
    if (item == null) return;
    setState(() => _printing = true);
    final result = await const LabelPrinter().print(
      store: ref.read(storeProvider),
      item: item,
      copies: _copies,
      pharmacy: _shop,
      template: _template,
    );
    if (!mounted) return;
    setState(() => _printing = false);
    _line.say(result.ok
        ? 'اتبعت للطابعة: $_copies ليبل'
        : (result.message ?? 'مفيش رد من الطابعة'));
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
              if (_notice != null)
                ErrorCard(
                  message: _notice!,
                  onRetry: () => setState(() => _notice = null),
                ),
              NoticeLine(controller: _line),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // One page: the sticker, the paper it comes out
                            // on, the item, then the printer and its log.
                            // Each part is headed and the page scrolls, so
                            // nothing is pushed off the bottom unseen.
                            _heading(palette, 'الليبل'),
                            const SizedBox(height: 6),
                            // Pick a field from the list, or touch it on the
                            // sticker: a small label with five lines on it has
                            // overlaps, and the one under his finger is not
                            // always the one he wants.
                            _fieldChooser(palette),
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: _addField,
                                icon: Icon(Icons.add_rounded,
                                    size: 18, color: palette.accent),
                                label: Text('أضف حقل',
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: palette.accent)),
                              ),
                            ),
                            const SizedBox(height: 2),
                            _canvas(palette),
                            const SizedBox(height: 8),
                            _pickedBar(palette),
                            _rule(palette),
                            _heading(palette, 'الورق'),
                            const SizedBox(height: 6),
                            _paper(palette),
                            _rule(palette),
                            _heading(palette, 'الصنف'),
                            const SizedBox(height: 6),
                            _itemCard(palette),
                            if (_item != null) ...[
                              const SizedBox(height: 8),
                              _expiryField(palette),
                            ],
                            _rule(palette),
                            _heading(palette, 'الطابعة'),
                            const SizedBox(height: 6),
                            _printerCard(palette),
                            _rule(palette),
                            _heading(palette, 'باركود الفاتورة'),
                            const SizedBox(height: 6),
                            _receiptBarcodeCard(palette),
                          ],
                        ),
                      ),
              ),
              _bottomBar(palette),
            ],
          ),
        ),
      ),
    );
  }

  Widget _top(Palette palette) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
        child: Row(
          children: [
            IconButton(
              onPressed: () => context.pop(),
              icon: Icon(Icons.arrow_forward_rounded, color: palette.ink),
            ),
            IconButton(
              onPressed: _importDesign,
              tooltip: 'استيراد قالب فارما فلاي',
              icon: Icon(Icons.upload_file_rounded, color: palette.accent),
            ),
            IconButton(
              onPressed: _exportDesign,
              tooltip: 'تصدير القالب كملف فارما فلاي',
              icon: Icon(Icons.download_rounded, color: palette.accent),
            ),
            const Spacer(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('إعدادات الطباعة',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: palette.ink)),
                Text('الليبل والباركود والطباعة في مكان واحد',
                    style: TextStyle(fontSize: 12, color: palette.muted)),
              ],
            ),
          ],
        ),
      );

  /// The sticker itself, at its own proportions, with every element of the
  /// design under his finger.
  Widget _canvas(Palette palette) {
    final design = _template.design;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: AspectRatio(
              aspectRatio: _template.widthMm /
                  (_template.heightMm <= 0 ? 1 : _template.heightMm),
              child: LayoutBuilder(builder: (context, box) {
                final scale = box.maxWidth / (_template.widthMm * 8);
                // The picture, with the handles laid on top of it.
                final sticker = Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: palette.line),
                  ),
                  padding: const EdgeInsets.all(2),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_picture != null)
                        Image.memory(_picture!,
                            fit: BoxFit.fill, filterQuality: FilterQuality.none)
                      else
                        const Center(child: CircularProgressIndicator()),
                      if (design != null)
                        for (var i = 0; i < design.elements.length; i++)
                          _handle(design, i, scale, palette),
                    ],
                  ),
                );
                if (design != null) {
                  // Raw pointer events, not a gesture: the page scrolls
                  // vertically, and a pan recogniser would lose the drag to the
                  // scroll view before the element ever moved.
                  return Listener(
                    onPointerDown: (event) =>
                        _pickAt(event.localPosition, scale, design),
                    onPointerMove: (event) {
                      if (_picked < 0) return;
                      _editElement(
                        _picked,
                        dxCm: event.delta.dx / scale / kDotsPerCm,
                        dyCm: event.delta.dy / scale / kDotsPerCm,
                      );
                    },
                    child: sticker,
                  );
                }
                // His own template: the layer decides which field a touch
                // means and where it lands, and it is tested on its own.
                return StickerDragLayer(
                  boxes: _boxes,
                  scale: scale,
                  fields: _template.fields,
                  dotsWide: (_template.widthMm * 8).round(),
                  dotsHigh: (_template.heightMm * 8).round(),
                  picked: _pickedField,
                  onPicked: (index) => setState(() => _pickedField = index),
                  onMoved: _applyFieldMove,
                  child: sticker,
                );
              }),
            ),
          ),
          const SizedBox(height: 6),
          Text(_caption,
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 11.5, color: palette.muted)),
          if (_item == null)
            Text('ده شكل التصميم — والطباعة بتاخد الصنف اللي تختاره',
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 11.5, color: palette.muted)),
          for (final warning in _importWarnings)
            Text(warning,
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 11.5, color: palette.warn)),
        ],
      ),
    );
  }

  /// The outline of one element on the sticker: the picked one is drawn so he
  /// can see what he is holding.
  Widget _handle(LabelDesign design, int index, double scale, Palette palette) {
    final element = design.elements[index];
    final sizeDots = element.sizePt * kDotsPerPt;
    final left = element.xCm * kDotsPerCm;
    final top = element.yCm * kDotsPerCm;
    final width =
        element.turned ? sizeDots : design.widthCm * kDotsPerCm - left;
    final height = element.turned ? element.yCm * kDotsPerCm : sizeDots;
    final picked = index == _picked;
    return Positioned(
      left: left * scale,
      top: (element.turned ? 0 : top) * scale,
      width: width * scale,
      height: height * scale,
      child: IgnorePointer(
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
                color: picked ? palette.accent : Colors.transparent,
                width: picked ? 2 : 0),
            color: picked ? palette.accent.withValues(alpha: 0.12) : null,
          ),
        ),
      ),
    );
  }

  void _pickAt(Offset position, double scale, LabelDesign? design) {
    if (design == null) return;
    var best = -1;
    var bestArea = double.infinity;
    for (var i = 0; i < design.elements.length; i++) {
      final rect = _rectOf(design, i, scale);
      if (!rect.contains(position)) continue;
      final area = rect.width * rect.height;
      if (area < bestArea) {
        bestArea = area;
        best = i;
      }
    }
    setState(() => _picked = best);
  }

  Rect _rectOf(LabelDesign design, int index, double scale) {
    final element = design.elements[index];
    final sizeDots = element.sizePt * kDotsPerPt;
    final left = element.xCm * kDotsPerCm;
    final top = element.yCm * kDotsPerCm;
    final width =
        element.turned ? sizeDots : design.widthCm * kDotsPerCm - left;
    final height = element.turned ? element.yCm * kDotsPerCm : sizeDots;
    return Rect.fromLTWH(left * scale, (element.turned ? 0 : top) * scale,
        width * scale, height * scale);
  }

  /// The picked element's own numbers: its size, and where it sits.
  Widget _pickedBar(Palette palette) {
    final design = _template.design;
    if (design == null || _picked < 0 || _picked >= design.elements.length) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: palette.line),
        ),
        child: Text(
            design == null
                ? 'استورد ملف فارما فلاي من فوق، وبعدها حرّك أي عنصر بإيدك على الليبل.'
                : 'المس أي عنصر على الليبل وحرّكه، أو كبّره وصغّره من هنا.',
            textAlign: TextAlign.end,
            style: TextStyle(fontSize: 12.5, color: palette.muted)),
      );
    }
    final element = design.elements[_picked];
    final name = switch (element.kind) {
      LabelFieldKind.pharmacy => 'اسم الصيدلية',
      LabelFieldKind.itemName => 'اسم الصنف',
      LabelFieldKind.price => 'السعر',
      LabelFieldKind.expiry => 'الصلاحية',
      LabelFieldKind.barcode => 'الباركود',
      LabelFieldKind.code => 'كود الصنف',
      LabelFieldKind.batch => 'التشغيلة',
      LabelFieldKind.freeText => 'سطر',
      null => 'عنصر',
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: palette.accent),
      ),
      child: Row(
        children: [
          _round(
              palette,
              Icons.remove_rounded,
              element.sizePt > 3
                  ? () => _editElement(_picked, sizePt: element.sizePt - 0.5)
                  : null),
          SizedBox(
            width: 62,
            // «نقطة» not «pt»: the rest of the screen is Arabic, and a Latin
            // abbreviation in the middle of it reads as a leftover.
            child: Text('${element.sizePt.toStringAsFixed(1)} نقطة',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: palette.ink)),
          ),
          _round(
              palette,
              Icons.add_rounded,
              element.sizePt < 40
                  ? () => _editElement(_picked, sizePt: element.sizePt + 0.5)
                  : null),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(name,
                    style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: palette.ink)),
                Text(
                    'س ${element.xCm.toStringAsFixed(2)} · '
                    'ص ${element.yCm.toStringAsFixed(2)} سم',
                    style: TextStyle(fontSize: 11.5, color: palette.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The paper and the printer: five numbers, always there.
  Widget _paper(Palette palette) => Container(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: palette.line),
        ),
        child: Column(
          children: [
            _stepper(palette, 'عرض الليبل', '${_template.widthMm} مم',
                onMinus: _template.widthMm > 20
                    ? () => _change(
                        _template.copyWith(widthMm: _template.widthMm - 1))
                    : null,
                onPlus: _template.widthMm < 80
                    ? () => _change(
                        _template.copyWith(widthMm: _template.widthMm + 1))
                    : null),
            _stepper(palette, 'طول الليبل', _mm(_template.heightMm),
                onMinus: _template.heightMm > 8
                    ? () => _change(
                        _template.copyWith(heightMm: _template.heightMm - 0.5))
                    : null,
                onPlus: _template.heightMm < 60
                    ? () => _change(
                        _template.copyWith(heightMm: _template.heightMm + 0.5))
                    : null),
            // Zero means the printer measures the roll itself. A number he
            // set makes the job feed a fixed length instead. Tap the number to
            // type what the ruler says: 12.5 is a real answer on this paper.
            _stepper(palette, 'الفراغ بين الليبلين',
                _template.gapMm == 0 ? 'تلقائي' : _mm(_template.gapMm),
                onValueTap: _editGap,
                onMinus: _template.gapMm > 0
                    ? () => _change(_template.copyWith(
                        gapMm: _template.gapMm <= 1 ? 0 : _template.gapMm - 1))
                    : null,
                onPlus: _template.gapMm < 40
                    ? () => _change(_template.copyWith(
                        gapMm: _template.gapMm == 0 ? 2 : _template.gapMm + 1))
                    : null),
            _stepper(palette, 'السواد', '${_template.density}',
                onMinus: _template.density > 0
                    ? () => _change(
                        _template.copyWith(density: _template.density - 1))
                    : null,
                onPlus: _template.density < 15
                    ? () => _change(
                        _template.copyWith(density: _template.density + 1))
                    : null),
            _stepper(palette, 'السرعة', '${_template.speed}',
                onMinus: _template.speed > 1
                    ? () =>
                        _change(_template.copyWith(speed: _template.speed - 1))
                    : null,
                onPlus: _template.speed < 6
                    ? () =>
                        _change(_template.copyWith(speed: _template.speed + 1))
                    : null),
            Padding(
              padding: const EdgeInsets.only(top: 2),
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
          ],
        ),
      );

  String get _caption {
    final size = 'ليبل ${_mm(_template.widthMm.toDouble())} × '
        '${_mm(_template.heightMm)}';
    // The field is the white space he can measure with a ruler. What the
    // printer is fed is that plus the sticker, so the caption says the sum in
    // the same words, and he can check both numbers on the paper.
    final feed = _mm(_template.heightMm + _template.gapMm.toDouble());
    final gap = _template.gapMm == 0
        ? 'الفراغ تلقائي (الطابعة بتقيس)'
        : 'الفراغ ${_template.gapMm} مم، والطابعة بتتغذى $feed كل مرة '
            '(طول الليبل + الفراغ)';
    final design = _template.design;
    return design == null ? '$size، $gap' : '${design.name} — $size، $gap';
  }

  /// The bar the phone draws on the receipt. It is the same bar as the label's,
  /// so its choices live on the same page: what it carries, which symbology,
  /// how tall, how much white beside it, whether the code is written under it,
  /// and whether it is there at all.
  Widget _receiptBarcodeCard(Palette palette) {
    final sample = docBarcodeValue(_doc,
        number: '49250',
        total: '87.50',
        name: 'أحمد علي',
        custom: _docCustom.text);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _switchRow(palette, 'البار على الفاتورة', _doc.on,
              (on) => _saveDoc(_doc.copyWith(on: on))),
          _chipRow(palette, 'البار بيشيل إيه', [
            for (final encode in DocBarcodeEncode.values)
              (
                switch (encode) {
                  DocBarcodeEncode.number => 'رقم الفاتورة',
                  DocBarcodeEncode.name => 'اسم العميل',
                  DocBarcodeEncode.total => 'الإجمالي',
                  DocBarcodeEncode.custom => 'من عندك',
                },
                _doc.encode == encode,
                () => _saveDoc(_doc.copyWith(encode: encode)),
              ),
          ]),
          if (_doc.encode == DocBarcodeEncode.custom)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextField(
                controller: _docCustom,
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 13, color: palette.ink),
                onChanged: (value) {
                  _docCustom.text = value;
                  _saveDoc(_doc.copyWith());
                },
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'اللي عايز البار يشيله',
                  hintStyle: TextStyle(fontSize: 12, color: palette.muted),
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
          _chipRow(palette, 'نوع البار', [
            (
              'CODE128',
              _doc.symbology == BarcodeSymbology.code128,
              () =>
                  _saveDoc(_doc.copyWith(symbology: BarcodeSymbology.code128)),
            ),
            (
              'EAN13',
              _doc.symbology == BarcodeSymbology.ean13,
              () => _saveDoc(_doc.copyWith(symbology: BarcodeSymbology.ean13)),
            ),
            (
              'CODE39',
              _doc.symbology == BarcodeSymbology.code39,
              () => _saveDoc(_doc.copyWith(symbology: BarcodeSymbology.code39)),
            ),
          ]),
          _stepper(palette, 'طول البار', '${_doc.heightMm.round()} مم',
              onMinus: _doc.heightMm > 6
                  ? () => _saveDoc(_doc.copyWith(heightMm: _doc.heightMm - 2))
                  : null,
              onPlus: _doc.heightMm < 40
                  ? () => _saveDoc(_doc.copyWith(heightMm: _doc.heightMm + 2))
                  : null),
          _stepper(palette, 'المسافة البيضا حواليه',
              '${_doc.quietZoneMm.round()} مم',
              onMinus: _doc.quietZoneMm > 1
                  ? () =>
                      _saveDoc(_doc.copyWith(quietZoneMm: _doc.quietZoneMm - 1))
                  : null,
              onPlus: _doc.quietZoneMm < 10
                  ? () =>
                      _saveDoc(_doc.copyWith(quietZoneMm: _doc.quietZoneMm + 1))
                  : null),
          _switchRow(palette, 'الكود مكتوب تحت البار', _doc.showText,
              (on) => _saveDoc(_doc.copyWith(showText: on))),
          if (docBarcodeType(_doc.symbology, sample) == null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'القيمة اللي البار بيشيلها مش مقروءة في النوع ده، فمش هيتطبع. '
                'غيّر النوع أو اللي البار بيشيله.',
                textAlign: TextAlign.end,
                style: TextStyle(
                    fontSize: 11.5, color: palette.onHot, height: 1.4),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _saveDoc(DocBarcode next) async {
    setState(() => _doc = next);
    await ref
        .read(storeProvider)
        .setAppSetting('barcode.receipt', next.encodeAsString());
  }

  Widget _switchRow(
          Palette palette, String label, bool value, ValueChanged<bool> on) =>
      Row(
        children: [
          Transform.scale(
            scale: 0.8,
            child: Switch(value: value, onChanged: on),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(label,
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 12.5, color: palette.ink)),
          ),
        ],
      );

  Widget _chipRow(Palette palette, String title,
          List<(String, bool, VoidCallback)> chips) =>
      Padding(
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
              children: [
                for (final chip in chips)
                  InkWell(
                    onTap: chip.$3,
                    borderRadius: BorderRadius.circular(Radii.pill),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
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

  Widget _heading(Palette palette, String text) => Text(
        text,
        textAlign: TextAlign.end,
        style: TextStyle(
            fontSize: 13, fontWeight: FontWeight.w800, color: palette.muted),
      );

  Widget _rule(Palette palette) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Container(height: 1, color: palette.line),
      );

  UsbDeviceInfo? get _printerDevice =>
      _devices.where((device) => device.canPrint).firstOrNull;

  /// The printer on the end of the cable, which way the label comes out, one
  /// test sticker, and what the last few jobs did.
  Widget _printerCard(Palette palette) {
    final device = _printerDevice;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.print_rounded, size: 20, color: palette.muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  device == null
                      ? (_devices.isEmpty
                          ? 'مفيش طابعة على السلك'
                          : 'جهاز متوصل بس مش طابعة')
                      : device.name,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: palette.ink),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _loadPrinter,
                borderRadius: BorderRadius.circular(Radii.pill),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: palette.app,
                    borderRadius: BorderRadius.circular(Radii.pill),
                  ),
                  child: Text('تحديث',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('اتجاه الليبل',
                  style: TextStyle(fontSize: 13, color: palette.ink)),
              const SizedBox(width: 10),
              for (final turn in const [0, 90, 180, 270])
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: InkWell(
                    onTap: () async {
                      await ref
                          .read(storeProvider)
                          .setAppSetting('printer.rotation', '$turn');
                      if (!mounted) return;
                      setState(() => _rotation = turn);
                    },
                    borderRadius: BorderRadius.circular(Radii.pill),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color:
                            _rotation == turn ? palette.tint : palette.surface,
                        borderRadius: BorderRadius.circular(Radii.pill),
                        border: Border.all(color: palette.line),
                      ),
                      child: Text('$turn°',
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: _rotation == turn
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: palette.ink)),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: device == null || _sending ? null : _printTest,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: palette.line),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Radii.field)),
              ),
              child: Text(_sending ? 'بيبعت…' : 'اطبع ليبل تجربة',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: palette.ink)),
            ),
          ),
          if (_outcome != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color:
                    _outcome!.startsWith('اتبعت') ? palette.tint : palette.hot,
                borderRadius: BorderRadius.circular(Radii.field),
              ),
              child: Text(_outcome!,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _outcome!.startsWith('اتبعت')
                          ? palette.ink
                          : palette.onHot)),
            ),
          ],
          const SizedBox(height: 4),
          for (final entry in _log)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Text(_clock(entry.at),
                      style: TextStyle(fontSize: 11.5, color: palette.muted)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      entry.ok
                          ? '${entry.kind == 'test' ? 'ليبل تجربة' : 'ليبل'} · ${entry.device}'
                          : 'فشل · ${entry.message.isEmpty ? 'مفيش رد' : entry.message}',
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12,
                          color: entry.ok ? palette.ink : palette.hot,
                          fontWeight:
                              entry.ok ? FontWeight.w500 : FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          // The fallback for a printer that will not agree with the paper: it
          // feeds one fixed length a copy and asks its sensor nothing.
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: _switchRow(
                palette,
                'تغذية ثابتة — تتجاهل حساس الطابعة',
                _template.blindFeed,
                (on) => _change(_template.copyWith(blindFeed: on))),
          ),
          if (_log.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text('لسه ما طبعش حاجة من التطبيق.',
                  style: TextStyle(fontSize: 12, color: palette.muted)),
            ),
        ],
      ),
    );
  }

  Future<void> _printTest() async {
    setState(() {
      _sending = true;
      _outcome = null;
    });
    final settings = await ref.read(storeProvider).appSettings();
    final shop = (settings['shop_name'] ?? '').trim();
    final result = await const LabelPrinter().printTestLabel(
      store: ref.read(storeProvider),
      pharmacy: shop.isEmpty ? 'الصيدلية' : shop,
    );
    if (!mounted) return;
    setState(() {
      _sending = false;
      _outcome = result.ok
          ? 'اتبعت للطابعة: ${groupDigits(result.bytes)} بايت'
          : 'مقدرتش أطبع: ${result.message ?? 'مفيش رد'}';
    });
    await _loadPrinter();
  }

  static String _clock(DateTime at) =>
      '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';

  /// Type the gap he measured. Halves are kept: a 12.5 mm sticker on a 25 mm
  /// pitch has 12.5 mm of white between it and the next.
  Future<void> _editGap() async {
    final field = TextEditingController(
        text: _template.gapMm == 0
            ? ''
            : _template.gapMm
                .toStringAsFixed(_template.gapMm % 1 == 0 ? 0 : 1));
    final answer = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('الفراغ بين الليبلين',
            textAlign: TextAlign.end, style: TextStyle(fontSize: 15)),
        content: TextField(
          controller: field,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.end,
          decoration: const InputDecoration(
            hintText: 'مثال: 12.5',
            helperText:
                'المسافة البيضا اللي بين آخر ليبل وأول الليبل اللي بعده',
            helperMaxLines: 2,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('auto'),
            child: const Text('تلقائي'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(field.text),
            child: const Text('تم'),
          ),
        ],
      ),
    );
    if (answer == null || !mounted) return;
    if (answer == 'auto') {
      _change(_template.copyWith(gapMm: 0));
      return;
    }
    final typed = double.tryParse(answer.trim().replaceAll(',', '.'));
    if (typed == null) return;
    final rounded = (typed.clamp(0, 40) * 2).round() / 2;
    _change(_template.copyWith(gapMm: rounded));
  }

  static String _mm(double value) {
    final text = value.toStringAsFixed(1);
    return '${text.replaceAll(RegExp(r'\.0$'), '')} مم';
  }

  Widget _stepper(Palette palette, String title, String value,
          {VoidCallback? onMinus,
          VoidCallback? onPlus,
          VoidCallback? onValueTap}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            _round(palette, Icons.remove_rounded, onMinus),
            SizedBox(
              width: 84,
              child: InkWell(
                onTap: onValueTap,
                child: Text(value,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: palette.ink)),
              ),
            ),
            _round(palette, Icons.add_rounded, onPlus),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 13.5, color: palette.ink)),
            ),
          ],
        ),
      );

  Widget _round(Palette palette, IconData icon, VoidCallback? onTap) =>
      SizedBox(
        width: 38,
        height: 38,
        child: Material(
          color: onTap == null ? palette.app : palette.surface,
          shape: CircleBorder(side: BorderSide(color: palette.line)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Icon(icon,
                size: 20, color: onTap == null ? palette.line : palette.ink),
          ),
        ),
      );

  /// The item that will be printed, chosen by search on this page.
  Widget _itemCard(Palette palette) => Material(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.card),
          onTap: _pickItem,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 18, 14, 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.card),
              border: Border.all(
                  color: _item == null ? palette.line : palette.accent),
            ),
            child: Row(
              children: [
                Icon(Icons.search_rounded, size: 20, color: palette.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(_item == null ? 'دوّر على صنف تطبعه' : _item!.name,
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: palette.ink)),
                      if (_item != null)
                        Text(
                            '${_item!.itemCode} · '
                            '${_item!.salesPrice.grouped} جم',
                            textAlign: TextAlign.end,
                            style:
                                TextStyle(fontSize: 12, color: palette.muted)),
                      if (_item != null && !_itemHasCode)
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton.icon(
                            onPressed: _makeCode,
                            icon: Icon(Icons.qr_code_2_rounded,
                                size: 17, color: palette.accent),
                            label: Text('الصنف ده مفيهوش باركود — اعمله كود',
                                style: TextStyle(
                                    fontSize: 12.5, color: palette.accent)),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  /// The date on this sticker. Typed here it stays here: the item's own
  /// expiry is what the purchases wrote, and this does not touch it.
  Widget _expiryField(Palette palette) => Container(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: palette.line),
        ),
        child: TextField(
          controller: _expiry,
          textAlign: TextAlign.end,
          keyboardType: TextInputType.datetime,
          style: TextStyle(fontSize: 14, color: palette.ink),
          onChanged: (_) => _draw(),
          decoration: InputDecoration(
            isDense: true,
            labelText: 'الصلاحية على الليبل (شهر/سنة)',
            hintText: _item?.expiryDate ?? 'مثال 09/2029',
            labelStyle: TextStyle(fontSize: 12.5, color: palette.muted),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
      );

  /// Choose a real item, then print it. Nothing prints a sample any more.
  Widget _bottomBar(Palette palette) => Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        decoration: BoxDecoration(
          color: palette.app,
          border: Border(top: BorderSide(color: palette.line)),
        ),
        child: Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: _item == null || _printing ? _pickItem : _print,
                style: FilledButton.styleFrom(
                  backgroundColor: palette.accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Radii.field)),
                ),
                child: Text(
                  _printing
                      ? 'بيطبع...'
                      : (_item == null ? 'اختار صنف واطبع' : 'اطبع $_copies'),
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SizedBox(
                  width: 130,
                  child: Text(_item == null ? 'مفيش صنف' : _item!.name,
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: palette.ink)),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _round(palette, Icons.remove_rounded,
                        _copies > 1 ? () => setState(() => _copies--) : null),
                    SizedBox(
                      width: 34,
                      child: Text('$_copies',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: palette.ink)),
                    ),
                    _round(palette, Icons.add_rounded,
                        _copies < 50 ? () => setState(() => _copies++) : null),
                  ],
                ),
              ],
            ),
          ],
        ),
      );
}

/// Search the catalog and pick the item to print.
class _ItemPicker extends ConsumerStatefulWidget {
  const _ItemPicker({required this.store});

  final PharmacyStore store;

  @override
  ConsumerState<_ItemPicker> createState() => _ItemPickerState();
}

class _ItemPickerState extends ConsumerState<_ItemPicker> {
  final TextEditingController _query = TextEditingController();
  List<Item> _results = const [];
  int _run = 0;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search(String value) async {
    final run = ++_run;
    if (value.trim().isEmpty) {
      setState(() => _results = const []);
      return;
    }
    final found = await widget.store.searchItems(value, limit: 20);
    if (!mounted || run != _run) return;
    setState(() => _results = found);
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 16,
          right: 16,
          top: 12),
      child: SizedBox(
        height: 420,
        child: Column(
          children: [
            TextField(
              controller: _query,
              autofocus: true,
              textAlign: TextAlign.end,
              onChanged: _search,
              style: TextStyle(fontSize: 15, color: palette.ink),
              decoration: InputDecoration(
                hintText: 'دوّر على صنف بالاسم أو الكود',
                hintStyle: TextStyle(fontSize: 13.5, color: palette.muted),
                prefixIcon: Icon(Icons.search_rounded, color: palette.muted),
                filled: true,
                fillColor: palette.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Radii.field),
                  borderSide: BorderSide(color: palette.line),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                itemCount: _results.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: palette.line),
                itemBuilder: (context, i) {
                  final item = _results[i];
                  return ListTile(
                    onTap: () => Navigator.of(context).pop(item),
                    title: Text(item.name,
                        textAlign: TextAlign.end,
                        style: TextStyle(fontSize: 14, color: palette.ink)),
                    subtitle: Text(
                        '${item.itemCode} · ${item.salesPrice.grouped} جم',
                        textAlign: TextAlign.end,
                        style: TextStyle(fontSize: 12, color: palette.muted)),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
