import 'package:flutter/material.dart';

import '../lib/theme/tokens.dart';
import 'frames_a.dart';

const Palette pc = kPalette;

Widget _brand(IconData icon, {Color? bg, Color? fg}) => Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        color: bg ?? pc.tint,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Icon(icon, size: 32, color: fg ?? pc.accent),
    );

Widget _title(String text, String sub) => Column(
      children: [
        Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 21, fontWeight: FontWeight.w800, color: pc.ink)),
        const SizedBox(height: 6),
        Text(sub,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, height: 1.6, color: pc.muted)),
      ],
    );

Widget _primary(String text) => SizedBox(
      height: 54,
      width: double.infinity,
      child: FilledButton(
        onPressed: () {},
        style: FilledButton.styleFrom(
          backgroundColor: pc.accent,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.button)),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: pc.onAccent)),
      ),
    );

Widget _ghost(String text) => SizedBox(
      height: 48,
      width: double.infinity,
      child: OutlinedButton(
        onPressed: () {},
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: pc.line),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.button)),
        ),
        child:
            Text(text, style: TextStyle(fontSize: 13.5, color: pc.muted)),
      ),
    );

Widget _page(List<Widget> children) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );

Widget _stat(String label, String value) => Row(
      children: [
        Text(label, style: TextStyle(fontSize: 12.5, color: pc.muted)),
        const Spacer(),
        Text(value,
            textDirection: TextDirection.ltr,
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w700, color: pc.ink)),
      ],
    );

Widget _progress(String label, String done, String total, double value) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(label,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: pc.ink)),
            const Spacer(),
            Text('$done / $total',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: pc.muted)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(Radii.pill),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 6,
            backgroundColor: pc.tint,
            valueColor: AlwaysStoppedAnimation<Color>(pc.accent),
          ),
        ),
      ],
    );

/// C1 — first open, nothing downloaded yet.
Widget frameC1() => _page([
      const Spacer(flex: 2),
      Center(child: _brand(Icons.cloud_download_outlined)),
      const SizedBox(height: 14),
      _title('داتا الصيدلية على السيرفر',
          'التطبيق ينزّل أصنافك وفواتيرك من السيرفر على طول.\nالشغل بيفضل متسجل هنا وهناك.'),
      const SizedBox(height: 18),
      panel(
        child: Column(
          children: [
            _stat('أصناف', '14,183'),
            const SizedBox(height: 8),
            _stat('فواتير بيع', '49,250'),
            const SizedBox(height: 8),
            _stat('فواتير موردين', '1,718'),
          ],
        ),
      ),
      const Spacer(flex: 3),
      _primary('حمّل 49,250 فاتورة و14,183 صنف'),
      const SizedBox(height: 10),
      _ghost('ابدأ من غير داتا'),
      const SizedBox(height: 12),
      Text('محتاج كود الصيدلية اللي عملته أول مرة.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11.5, color: pc.muted)),
    ]);

/// C2 — downloading, with a real count.
Widget frameC2() => _page([
      const Spacer(flex: 2),
      Center(child: _brand(Icons.sync)),
      const SizedBox(height: 14),
      _title('بننزّل داتا الصيدلية', 'سيب التطبيق مفتوح لحد ما يخلص.'),
      const SizedBox(height: 22),
      _progress('أصناف', '4,820', '14,183', 0.34),
      const SizedBox(height: 14),
      _progress('فواتير بيع', '12,300', '49,250', 0.25),
      const SizedBox(height: 14),
      _progress('فواتير موردين', '640', '1,718', 0.37),
      const Spacer(flex: 3),
      Row(
        children: [
          Text('الوقت الباقي حوالي 4 دقايق',
              style: TextStyle(fontSize: 12, color: pc.muted)),
          const Spacer(),
          Text('30%',
              textDirection: TextDirection.ltr,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: pc.accent)),
        ],
      ),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(Radii.pill),
        child: LinearProgressIndicator(
          value: 0.30,
          minHeight: 8,
          backgroundColor: pc.tint,
          valueColor: AlwaysStoppedAnimation<Color>(pc.accent),
        ),
      ),
      const SizedBox(height: 16),
      _ghost('كمّل في الخلفية'),
    ]);

/// C3 — what came back.
Widget frameC3() => _page([
      const Spacer(flex: 2),
      Center(child: _brand(Icons.check_rounded)),
      const SizedBox(height: 14),
      _title('رجعت الداتا', 'دي اللي نزلت من السيرفر على الموبايل.'),
      const SizedBox(height: 18),
      panel(
        child: Column(
          children: [
            _stat('أصناف', '14,183'),
            const SizedBox(height: 8),
            _stat('فواتير بيع', '49,250'),
            const SizedBox(height: 8),
            _stat('فواتير موردين', '1,718'),
            const SizedBox(height: 8),
            _stat('موردين', '584'),
            Divider(height: 18, color: pc.line),
            Row(
              children: [
                Text('إجمالي المبيعات',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: pc.ink)),
                const Spacer(),
                Text('6,120,524.90',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: pc.ink)),
              ],
            ),
          ],
        ),
      ),
      const Spacer(flex: 3),
      _primary('ابدأ البيع'),
    ]);

/// C4 — the honest one: the server has nothing for this shop yet.
Widget frameC4() => _page([
      const Spacer(flex: 2),
      Center(child: _brand(Icons.cloud_off_outlined, bg: pc.warm, fg: pc.onWarm)),
      const SizedBox(height: 14),
      _title('مفيش داتا على السيرفر للصيدلية دي',
          'دي أول مرة تتفتح، والسيرفر فاضي.\nابدأ من الأول، وأي عملية بتعملها بتتسجل وبتروح لوحدها.'),
      const Spacer(flex: 3),
      _primary('ابدأ من الأول'),
      const SizedBox(height: 10),
      _ghost('جرّب تنزّل تاني'),
      const SizedBox(height: 12),
      Text('تقدر ترجع للتنزيل في أي وقت من الإعدادات › المزامنة.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11.5, color: pc.muted)),
    ]);
