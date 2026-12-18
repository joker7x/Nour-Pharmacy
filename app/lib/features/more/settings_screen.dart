import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';

/// الإعدادات — what the app knows about itself: the shop, the label size, the
/// version and where the data lives. Nothing here pretends to be a setting the
/// app cannot yet keep.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const String version = '0.1.6';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = kPalette;
    return SubPage(
      title: 'الإعدادات',
      subtitle: 'صيدلية النور',
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          ListRow(
            title: 'اسم الصيدلية',
            subtitle: 'يظهر أعلى ملصق الباركود',
            value: 'صيدلية النور',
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
                : 'قاعدة بيانات على الجهاز · تشتغل بدون نت',
            value: kIsWeb ? 'ذاكرة' : 'على الجهاز',
          ),
          ListRow(
            title: 'الإصدار',
            subtitle: 'تطبيق إدارة صيدلية',
            value: version,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              'النسخ الاحتياطي والمزامنة مع السيرفر لسه مش مفعّلين. '
              'الطباعة بتخرج من طابعة الجهاز، والباركود بيتطبع 40 × 25 مم.',
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 11.5, color: palette.muted),
            ),
          ),
        ],
      ),
    );
  }
}
