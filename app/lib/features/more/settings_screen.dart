import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/label_template.dart';
import '../../data/providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';

/// الإعدادات — what the app knows about itself: the shop, the label size, the
/// version and where the data lives. Nothing here pretends to be a setting the
/// app cannot yet keep.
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
  String _shop = 'صيدلية النور';
  String _phone = '';
  String _templates = '';
  String _defaultTemplate = '';
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final values = await ref.read(storeProvider).appSettings();
    if (!mounted) return;
    setState(() {
      _shop = values['shop_name'] ?? 'صيدلية النور';
      _phone = values['shop_phone'] ?? '';
      _templates = values['label.templates'] ?? '';
      _defaultTemplate = values['label.default'] ?? '';
      _loaded = true;
    });
  }

  /// The shop's name is his: typed here and kept beside the data, and every
  /// receipt and label reads it.
  Future<void> _renameShop() async {
    final field = TextEditingController(text: _shop);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kPalette.surface,
        title: Text('اسم الصيدلية',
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
            onPressed: () =>
                Navigator.of(dialogContext).pop(field.text.trim()),
            child: Text('حفظ',
                style: TextStyle(fontSize: 14, color: kPalette.accent)),
          ),
        ],
      ),
    );
    field.dispose();
    if (value == null || value.isEmpty || !mounted) return;
    await ref.read(storeProvider).setAppSetting('shop_name', value);
    if (!mounted) return;
    setState(() => _shop = value);
  }

  /// The shop's own number, printed under its name on the receipt. Empty
  /// until he fills it, and the receipt draws nothing when it is empty.
  Future<void> _setPhone() async {
    final field = TextEditingController(text: _phone);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kPalette.surface,
        title: Text('تليفون الصيدلية',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: kPalette.ink)),
        content: TextField(
          controller: field,
          autofocus: true,
          textAlign: TextAlign.end,
          keyboardType: TextInputType.phone,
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
    if (value == null || !mounted) return;
    await ref.read(storeProvider).setAppSetting('shop_phone', value);
    if (!mounted) return;
    setState(() => _phone = value);
  }

  /// The label's own size, from the template he designed, so this line can
  /// never disagree with the label screen.
  String get _labelSize {
    final saved = LabelTemplate.decodeAll(_templates);
    final wanted = _defaultTemplate;
    final chosen = saved.where((t) => t.name == wanted);
    final template = chosen.isNotEmpty
        ? chosen.first
        : (saved.isNotEmpty ? saved.first : const LabelTemplate(name: 'ليبل صنف'));
    return '\u2066${template.widthMm} × ${template.heightMm}\u2069 مم';
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return SubPage(
      title: 'الإعدادات',
      subtitle: _shop,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          ListRow(
            title: 'اسم الصيدلية',
            subtitle: 'يظهر على الفاتورة وملصق الباركود · اضغط لتغييره',
            value: _shop,
            onTap: _loaded ? _renameShop : null,
          ),
          ListRow(
            title: 'مقاس الملصق',
            subtitle: 'XP-233B · 40 × 25 مم',
            value: '\u200E40 × 25',
          ),
          ListRow(
            title: 'طريقة الدفع',
            subtitle: 'كل البيع كاش · مفيش آجل ولا أرصدة',
            value: 'كاش',
          ),
          ListRow(
            title: 'مكان البيانات',
            subtitle: kIsWeb
                ? 'نسخة تجربة على المتصفح: البيانات في الذاكرة وبتضيع مع التحديث'
                : 'محفوظة على الموبايل نفسه · بتفضل زي ما هي لو قفلت التطبيق '
                    'أو رجعت تفتحه، ومش محتاجة نت',
            value: kIsWeb ? 'ذاكرة' : 'على الموبايل',
          ),
          ListRow(
            title: 'تليفون الصيدلية',
            subtitle: 'تحت الاسم على الفاتورة · سيبها فاضية لو مش عايزه',
            value: _phone.isEmpty ? '—' : _phone,
            onTap: _loaded ? _setPhone : null,
          ),
          ListRow(
            title: 'الإصدار',
            subtitle: 'من البناء نفسه',
            value: SettingsScreen.buildNumber.isEmpty
                ? SettingsScreen.version
                : '${SettingsScreen.version} (${SettingsScreen.buildNumber})',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              'النسخ الاحتياطي والمزامنة مع السيرفر لسه مش مفعّلين. '
              'الطباعة بتخرج من طابعة الجهاز، والليبل بمقاس $_labelSize '
              'زي ما هو متظبط في تصميم الليبل.',
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 11.5, color: palette.muted),
            ),
          ),
        ],
      ),
    );
  }
}
