import '../../data/error_text.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_selector/file_selector.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pharma_core/pharma_core.dart' show BackupVerdict, Money;

import '../../data/backup.dart';
import '../../data/backup_files.dart';
import '../../data/label_template.dart';
import '../../data/providers.dart';
import '../../data/revision.dart';
import '../../widgets/common.dart';
import '../../widgets/notice.dart';
import '../../data/sync/snapshot_download.dart';
import '../../data/sync/sync_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';

/// الإعدادات — the shop's own facts and the app's own numbers, all of them
/// editable and all of them read back from where they are stored, so a save
/// visibly lands on the screen it was made from.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  /// The version comes from the build, not from a line someone forgot to edit.
  static const String version = String.fromEnvironment(
    'FLUTTER_BUILD_NAME',
    defaultValue: '0.0.0',
  );

  static const String buildNumber = String.fromEnvironment(
    'FLUTTER_BUILD_NUMBER',
    defaultValue: '',
  );

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _shop = 'الصيدلية';
  String _phone = '';
  String _templates = '';
  String _defaultTemplate = '';
  int _rounding = 0;
  int _lowStock = 10;
  int _discount = 0;
  int _paperWidth = 80;
  bool _loaded = false;

  /// Where an exported label design goes: the share sheet or a folder.
  String _labelExport = kLabelExportShare;

  /// What the server copy is doing right now: a counter while it runs, the
  /// reason it stopped when it does.
  String _snapshot = '';
  bool _downloading = false;

  /// Whether today's shift has been closed. Null until the store has answered,
  /// so the card never shows a state it has not read.
  bool? _shiftClosed;

  /// When the last copy was written, if one ever was. The row used to read
  /// «اتعملت؟», a question mark where the answer belongs.
  DateTime? _lastBackup;

  /// The number this phone's shop is linked with, or null while it is not.
  String? _linkedPhone;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final values = await ref.read(storeProvider).appSettings();
    if (!mounted) return;
    setState(() {
      _shop = values['shop_name'] ?? 'الصيدلية';
      _phone = values['shop_phone'] ?? '';
      _templates = values['label.templates'] ?? '';
      _defaultTemplate = values['label.default'] ?? '';
      _rounding = int.tryParse(values['money.rounding'] ?? '') ?? 0;
      _lowStock = int.tryParse(values['stock.low_default'] ?? '') ?? 10;
      _discount = int.tryParse(values['sale.default_discount'] ?? '') ?? 0;
      _paperWidth = int.tryParse(values['paper.width'] ?? '') ?? 80;
      _labelExport = values[kLabelExportKey] ?? kLabelExportShare;
      _loaded = true;
    });
    await _loadLink();
    await _loadShiftState();
    final stored = DateTime.tryParse(values['backup.last'] ?? '');
    final newest = stored ?? await BackupFiles.latest();
    if (!mounted) return;
    setState(() => _lastBackup = newest);
  }

  /// مفتوحة or مقفولة: read from the shifts the store keeps, not a guess. A
  /// shift is closed when today's own closing record exists.
  Future<void> _loadShiftState() async {
    try {
      final shifts = await ref.read(storeProvider).closedShifts(limit: 1);
      final closed = shifts.isNotEmpty && shifts.first.date == todayKey(DateTime.now());
      if (!mounted) return;
      setState(() => _shiftClosed = closed);
    } catch (_) {
      if (mounted) setState(() => _shiftClosed = null);
    }
  }

  Future<void> _loadLink() async {
    try {
      final phone = await ref.read(syncEngineProvider).shopPhone();
      if (!mounted) return;
      setState(() => _linkedPhone = phone.isEmpty ? null : phone);
    } catch (_) {
      if (mounted) setState(() => _linkedPhone = null);
    }
  }

  /// «آخر نسخة 24/12/2026» when there is one, «لسه مفيش نسخة» when there is
  /// not: the row answers, it does not ask.
  String get _backupValue {
    final at = _lastBackup;
    if (at == null) return 'لسه مفيش نسخة';
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(at.day)}/${two(at.month)}/${at.year}';
  }

  Future<void> _save(String key, String value) async {
    await ref.read(storeProvider).setAppSetting(key, value);
    // The name is printed on home and on المزيد, both of which are still
    // mounted behind this screen.
    if (key == 'shop_name' || key == 'label.pharmacy') {
      ref.read(headerRevisionProvider).bump();
    }
    await _load();
  }

  /// The shop's name is his: typed here and kept beside the data, and every
  /// receipt and label reads it.
  Future<void> _renameShop() async {
    final value = await _askText('اسم الصيدلية', _shop);
    if (value == null || value.isEmpty) return;
    await _save('shop_name', value);
  }

  Future<void> _setPhone() async {
    final value = await _askText('تليفون الصيدلية', _phone);
    if (value == null) return;
    await _save('shop_phone', value);
  }

  Future<String?> _askText(String title, String current) async {
    final field = TextEditingController(text: current);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kPalette.surface,
        title: Text(title,
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: kPalette.ink)),
        content: TextField(
          controller: field,
          autofocus: true,
          textAlign: TextAlign.end,
          style: TextStyle(fontSize: 15, color: kPalette.ink),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('رجوع',
                style: TextStyle(fontSize: 14, color: kPalette.ink)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(field.text.trim()),
            child: Text('حفظ',
                style: TextStyle(fontSize: 14, color: kPalette.accent)),
          ),
        ],
      ),
    );
    field.dispose();
    return value;
  }

  /// A number he can step or type: the rounding, the low-stock line, the
  /// default discount, the paper width.
  Future<void> _setNumber({
    required String title,
    required String key,
    required int current,
    int min = 0,
    int max = 100,
    String suffix = '',
  }) async {
    final field = TextEditingController(text: '$current');
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kPalette.surface,
        title: Text(title,
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: kPalette.ink)),
        content: TextField(
          controller: field,
          autofocus: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 22, fontWeight: FontWeight.w700, color: kPalette.ink),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('رجوع',
                style: TextStyle(fontSize: 14, color: kPalette.ink)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(field.text.trim()),
            child: Text('حفظ',
                style: TextStyle(fontSize: 14, color: kPalette.accent)),
          ),
        ],
      ),
    );
    field.dispose();
    final parsed = int.tryParse(value ?? '');
    if (parsed == null) return;
    final clamped = parsed < min ? min : (parsed > max ? max : parsed);
    await _save(key, '$clamped');
  }

  /// The label's own size, from the template he designed, so this screen can
  /// never disagree with the label screen.
  LabelTemplate get _labelTemplate {
    final saved = LabelTemplate.decodeAll(_templates);
    final chosen = saved.where((t) => t.name == _defaultTemplate);
    if (chosen.isNotEmpty) return chosen.first;
    if (saved.isNotEmpty) return saved.first;
    return LabelTemplate.shipped;
  }

  /// What this page has to tell him. It lives in the page, under the header,
  /// not over the footer he is about to tap.
  final NoticeController _notice = NoticeController();

  @override
  void dispose() {
    _notice.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return SubPage(
      title: 'الإعدادات',
      subtitle: _shop,
      notice: NoticeLine(controller: _notice),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _shopCard(palette),
          _section(palette, 'أرقام الشغل'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                Row(children: [
                  Expanded(
                    child: _numberCard(
                      palette,
                      label: 'عرض ورق الفاتورة',
                      value: '$_paperWidth',
                      unit: 'مم',
                      onEdit: _loaded
                          ? () => _setNumber(
                              title: 'عرض ورق الفاتورة',
                              key: 'paper.width',
                              current: _paperWidth,
                              min: 58,
                              max: 112,
                              suffix: ' مم')
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _numberCard(
                      palette,
                      label: 'مقاس الليبل',
                      value: '\u2066${_labelTemplate.widthMm} × ${_labelTemplate.heightMm}\u2069',
                      unit: 'مم',
                      onEdit: () => context.push('/label'),
                    ),
                  ),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: _numberCard(
                      palette,
                      label: 'حد النواقص',
                      value: '$_lowStock',
                      unit: 'علبة',
                      onEdit: _loaded
                          ? () => _setNumber(
                              title: 'حد النواقص',
                              key: 'stock.low_default',
                              current: _lowStock,
                              max: 999)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _numberCard(
                      palette,
                      label: 'خصم الفاتورة',
                      value: '$_discount',
                      unit: '٪',
                      onEdit: _loaded
                          ? () => _setNumber(
                              title: 'الخصم الافتراضي',
                              key: 'sale.default_discount',
                              current: _discount,
                              max: 50)
                          : null,
                    ),
                  ),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: _numberCard(
                      palette,
                      label: 'تقريب الفاتورة',
                      value: _rounding == 0 ? 'من غير تقريب' : 'لأقرب جنيه',
                      onEdit: _loaded
                          ? () => _save(
                              'money.rounding', _rounding == 0 ? '1' : '0')
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _numberCard(
                      palette,
                      label: 'الوردية والكاش',
                      value: _shiftClosed == null
                          ? 'الوردية'
                          : (_shiftClosed! ? 'مقفولة' : 'مفتوحة'),
                      onEdit: () => context.push('/shift'),
                    ),
                  ),
                ]),
              ],
            ),
          ),
          _section(palette, 'البيانات والنسخ'),
          ListRow(
            title: 'مكان البيانات',
            subtitle: kIsWeb
                ? 'نسخة تجربة على المتصفح: البيانات في الذاكرة وبتضيع مع التحديث'
                : 'محفوظة على الموبايل نفسه · بتفضل زي ما هي لو قفلت التطبيق '
                    'أو رجعت تفتحه، ومش محتاجة نت',
            value: kIsWeb ? 'ذاكرة' : 'على الموبايل',
          ),
          ListRow(
            title: _linkedPhone == null ? 'اربط الصيدلية بالسيرفر' : 'المزامنة',
            subtitle: _linkedPhone == null
                ? 'الموبايل لسه مش مربوط — نفس الرقم وكلمة السر تفتح نفس الصيدلية '
                    'على أي موبايل تاني، وداتا الموبايل ده تفضل زي ما هي'
                : 'اللي على الموبايل واللي على السيرفر، جنب بعض',
            value: _linkedPhone == null ? 'اربط' : 'اعرض',
            onTap: () async {
              if (_linkedPhone == null) {
                await context.push('/account');
                await _loadLink();
                return;
              }
              context.push('/sync');
            },
          ),
          ListRow(
            title: 'نسخة احتياطية من ملف البيانات',
            subtitle: 'بيتنسخ على الموبايل · المزامنة مع السيرفر لسه مش مفعّلة',
            value: _backupValue,
            onTap: _loaded ? _backup : null,
          ),
          ListRow(
            title: 'ابعت النسخة',
            subtitle:
                'تبعت آخر نسخة لنفسك على واتساب أو درايف أو على الكمبيوتر',
            value: kIsWeb ? 'الموبايل بس' : 'مشاركة',
            onTap: kIsWeb ? null : _sendCopy,
          ),
          ListRow(
            title: 'نزّل نسخة من السيرفر',
            subtitle:
                'كل اللي على السيرفر في ملف واحد · بيفتح شيت المشاركة عشان تبعته لأي حد',
            value: kIsWeb
                ? 'الموبايل بس'
                : (_downloading
                    ? 'بينزّل…'
                    : (_snapshot.isEmpty ? 'تنزيل' : _snapshot)),
            onTap: kIsWeb || _downloading || !_loaded ? null : _downloadSnapshot,
          ),
          // Restoring replaces the books, so it sits on its own, away from the
          // rows he taps every day.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: InkWell(
              onTap: kIsWeb ? null : _restore,
              borderRadius: BorderRadius.circular(Radii.card),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(
                  color: palette.hot,
                  borderRadius: BorderRadius.circular(Radii.card),
                ),
                child: Row(
                  children: [
                    Icon(Icons.chevron_left_rounded,
                        size: 20, color: palette.muted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('رجّع نسخة',
                              style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: palette.danger)),
                          const SizedBox(height: 2),
                          Text(
                              'بيختار ملف وبيتأكد منه قبل ما يغيّر حاجة',
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                  fontSize: 11.5, color: palette.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _section(palette, 'أدوات'),
          ListRow(
            title: 'دمج ملف أدوية',
            subtitle: 'بيملى الفاضي بس: المادة الفعالة، الشركة، الشكل، التصنيف '
                '· بياخد نسخة احتياطية الأول',
            value: 'دمج',
            onTap: () => context.push('/merge'),
          ),
          ListRow(
            title: 'تصدير القالب',
            subtitle:
                'مشاركة: يفتح شيت المشاركة على طول · مجلد: تختار مكان الملف',
            value: _labelExport == kLabelExportFolder ? 'مجلد' : 'مشاركة',
            onTap: _loaded ? _toggleLabelExport : null,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Text(
              kIsWeb
                  ? 'النسخة دي للعرض على المتصفح: مفيش فيها بياناتك، وكل حاجة '
                      'بترجع زي ما كانت مع تحديث الصفحة.'
                  : 'بياناتك على الموبايل ومش محتاجة نت. المزامنة مع السيرفر '
                      'لسه مش مفعّلة، فالنسخة الاحتياطية هي اللي بتحفظ لك نسخة '
                      'تانية على الجهاز.'
                      '\n\nالإصدار ${SettingsScreen.version}'
                      '${SettingsScreen.buildNumber.isEmpty ? '' : ' (${SettingsScreen.buildNumber})'}',
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 11.5, color: palette.muted),
            ),
          ),
        ],
      ),
    );
  }

  /// The shop, at the top: its name big enough to read from a step back, the
  /// number under it, and the pencil where a pencil belongs.
  Widget _shopCard(Palette palette) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 14, 16, 14),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: palette.line),
          ),
          child: Row(
            children: [
              InkWell(
                onTap: _loaded ? _renameShop : null,
                borderRadius: BorderRadius.circular(Radii.field),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: palette.tint,
                    borderRadius: BorderRadius.circular(Radii.field),
                  ),
                  child: Icon(Icons.edit_outlined,
                      size: 20, color: palette.accent),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: _loaded ? _setPhone : null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(_shop,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: palette.ink)),
                      const SizedBox(height: 2),
                      Text(_phone.isEmpty ? 'مفيش تليفون' : _phone,
                          style: TextStyle(
                              fontSize: 12.5, color: palette.muted)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  /// One number of the shop: what it is, and the number itself as the loudest
  /// thing in the card. The pencil opens the same window the row used to.
  Widget _numberCard(
    Palette palette, {
    required String label,
    required String value,
    String? unit,
    VoidCallback? onEdit,
  }) =>
      Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 12, 12),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: palette.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              children: [
                InkWell(
                  onTap: onEdit,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.edit_outlined,
                        size: 15, color: palette.muted),
                  ),
                ),
                const Spacer(),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: palette.muted)),
              ],
            ),
            const SizedBox(height: 14),
            Center(
              child: Text.rich(
              TextSpan(children: [
                TextSpan(
                    text: value,
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: palette.ink)),
                if (unit != null)
                  TextSpan(
                      text: ' $unit',
                      style: TextStyle(fontSize: 12, color: palette.muted)),
              ]),
                textAlign: TextAlign.center,
                maxLines: 1,
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      );

  /// Takes the latest copy, making one now if the day has none, and hands it to
  /// the share sheet so it can leave the phone.
  Future<void> _sendCopy() async {
    try {
      final file = await ref.read(backupProvider)();
      if (file == null) {
        _say('المشاركة بتشتغل على الموبايل، مش على نسخة المتصفح.');
        return;
      }
      await BackupFiles.share(file);
      _say('اختار فين تبعته: واتساب، درايف، أو الكمبيوتر.');
    } catch (error) {
      _say('مقدرتش أبعته — ${plainError(error)}');
    }
  }

  /// Puts a copy back. The picked file is read first, the shop as it stands is
  /// kept, and only then is anything replaced.
  Future<void> _restore() async {
    final picked = await openFile();
    if (picked == null) return;
    final info = BackupFiles.inspect(picked.path);
    if (!info.restorable) {
      await _tell(
        title: info.verdict == BackupVerdict.notPharmacy
            ? 'الملف ده مش نسخة من دفاتر الصيدلية'
            : 'الملف تالف',
        body: info.verdict == BackupVerdict.notPharmacy
            ? 'مفيش فيه فواتير وأصناف، فمش نسخة من دفاترك. مفيش حاجة اتغيرت.'
            : 'مقدرتش أقرا الملف. مفيش حاجة اتغيرت.',
        accept: 'تمام',
      );
      return;
    }
    final confirmed = await _tell(
      title: 'ترجّع النسخة دي؟',
      body: 'فيها ${info.tickets} فاتورة، و${info.items} صنف، '
          'وإجمالي مبيعات ${Money(info.sold).grouped}'
          '${info.lastInvoice == null ? '' : '، وآخر فاتورة ${info.lastInvoice}'}.'
          '\n\nالدفاتر اللي على الموبايل هتتستبدل بيها، وهنحفظلك نسخة من '
          'اللي موجود قبل ما نغيّر حاجة.',
      accept: 'رجّع النسخة',
      danger: true,
    );
    if (confirmed != true || !mounted) return;
    String? kept;
    try {
      final store = ref.read(storeProvider);
      kept = await BackupFiles.keepCurrent(store, DateTime.now());
      await BackupFiles.replaceDatabase(picked.path);
      if (!mounted) return;
      await _tell(
        title: 'رجعت النسخة',
        body: '${info.tickets} فاتورة، و${info.purchases} فاتورة مشتريات، '
            'و${info.items} صنف، وإجمالي مبيعات ${Money(info.sold).grouped}'
            '${info.lastInvoice == null ? '' : '، وآخر فاتورة ${info.lastInvoice}'}.'
            '\n\nاقفل التطبيق وافتحه تاني وهتلاقي الدفاتر زي ما كانت. '
            'نسخة اللي كان موجود محفوظة باسم ${kept.split('/').last}.',
        accept: 'تمام',
      );
    } catch (error) {
      try {
        if (kept != null) await BackupFiles.putBack(kept);
      } catch (_) {}
      if (!mounted) return;
      await _tell(
        title: 'الاسترجاع وقف',
        body:
            'رجّعت الدفاتر اللي كانت على الموبايل زي ما هي. ${plainError(error)}',
        accept: 'تمام',
      );
    }
  }

  Future<bool?> _tell({
    required String title,
    required String body,
    required String accept,
    bool danger = false,
  }) =>
      showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: kPalette.surface,
          title: Text(title,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: kPalette.ink)),
          content: Text(body,
              style: TextStyle(
                  fontSize: 13.5, height: 1.5, color: kPalette.muted)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text('رجوع',
                  style: TextStyle(fontSize: 14, color: kPalette.ink)),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(accept,
                  style: TextStyle(
                      fontSize: 14,
                      color: danger ? kPalette.danger : kPalette.accent)),
            ),
          ],
        ),
      );

  /// The server's own copy of his shop, written to a file and handed to the
  /// share sheet. The token never leaves the app: it is read from the store
  /// here and used as a header, and nothing about it reaches the screen or a
  /// log. A run the line cuts short keeps its file and carries on next time.
  Future<void> _downloadSnapshot() async {
    setState(() {
      _downloading = true;
      _snapshot = '';
    });
    try {
      final dir = await getTemporaryDirectory();
      final result = await SnapshotDownload(
        ref.read(storeProvider),
        ref.read(syncClientProvider),
      ).run(dir, onProgress: (lines, bytes) {
        if (!mounted) return;
        setState(() => _snapshot = '${_thousands(lines)} سطر · ${_size(bytes)}');
      });
      if (!mounted) return;
      setState(() => _downloading = false);
      if (!result.ok) {
        _say(result.error ?? 'النسخة ما نزلتش.');
        return;
      }
      await BackupFiles.share(result.path!,
          title: 'نسخة داتا الصيدلية', mime: 'application/x-ndjson');
      if (!mounted) return;
      _say('نزلت نسخة من السيرفر: ${_thousands(result.lines)} سطر · '
          '${_size(result.bytes)} — اختار فين تبعتها.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _downloading = false);
      _say('مقدرتش أنزّل النسخة — ${plainError(error)}');
    }
  }

  /// 14197 reads as 14,197: a number he can check against the sync screen.
  static String _thousands(int value) {
    final digits = value.toString();
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    return out.toString();
  }

  static String _size(int bytes) {
    if (bytes < 1024) return '$bytes بايت';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} كيلو';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} ميجا';
  }

  /// The export goes to the share sheet unless he asks for a folder. One tap
  /// either way, and the choice is stored where the next build reads it back.
  Future<void> _toggleLabelExport() async {
    final next = _labelExport == kLabelExportFolder
        ? kLabelExportShare
        : kLabelExportFolder;
    await ref.read(storeProvider).setAppSetting(kLabelExportKey, next);
    if (!mounted) return;
    setState(() => _labelExport = next);
    _say(next == kLabelExportFolder
        ? 'التصدير بقى لمجلد تختاره'
        : 'التصدير بقى شيت المشاركة على طول');
  }

  void _say(String message) {
    if (!mounted) return;
    _notice.say(message);
  }

  /// A copy of the database beside the original, with the day in its name, so
  /// a backup is a real file he can find rather than a promise.
  Future<void> _backup() async {
    String message;
    try {
      final file = await ref.read(backupProvider)();
      message = file == null
          ? 'النسخة الاحتياطية بتشتغل على الموبايل، مش على نسخة المتصفح.'
          : 'اتعملت نسخة: ${file.split('/').last}';
      if (file != null) {
        await ref
            .read(storeProvider)
            .setAppSetting('backup.last', DateTime.now().toIso8601String());
        await _load();
      }
    } catch (error) {
      message = 'مقدرتش أعمل نسخة — ${plainError(error)}';
    }
    if (!mounted) return;
    _say(message);
  }

  Widget _section(Palette palette, String title) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
        child: Text(title,
            textAlign: TextAlign.end,
            style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: palette.muted)),
      );
}
