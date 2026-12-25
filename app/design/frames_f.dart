import 'package:flutter/material.dart';

import '../lib/theme/tokens.dart';

/// Three directions for the stock page. They differ in what the page leads
/// with, not in colour: the state of the whole stock, the list itself, and the
/// work that needs doing. Same palette, same type, same phone.
const Palette pf = kPalette;

/// The amber state, dark enough to read on his phone.
const Color kAmber = Color(0xFF9A6200);

// The shop's numbers, the same in all three frames so they can be compared.
const String kItems = '14,183';
const String kValue = '1,284,500.00';
const String kSaleValue = '1,905,340.00';
const int kOut = 12;
const int kLow = 84;
const int kExpiring = 37;
const int kDead = 2306;

Widget _top(String title, String sub) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(
        children: [
          Icon(Icons.arrow_back_ios_new, size: 16, color: pf.ink),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: pf.ink)),
                Text(sub, style: TextStyle(fontSize: 11, color: pf.muted)),
              ],
            ),
          ),
          Icon(Icons.qr_code_scanner, size: 19, color: pf.muted),
          const SizedBox(width: 14),
          Icon(Icons.more_vert, size: 19, color: pf.muted),
        ],
      ),
    );

Widget _search(String hint, {Widget? trailing}) => Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: pf.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: pf.line.withValues(alpha: 0.8)),
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: 18, color: pf.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(hint,
                style: TextStyle(fontSize: 13, color: pf.muted),
                overflow: TextOverflow.ellipsis),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );

Widget _chip(String text, {bool on = false, Color? fg}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: on ? pf.accent : pf.surface,
        borderRadius: BorderRadius.circular(Radii.pill),
        border: on ? null : Border.all(color: pf.line),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: on ? pf.onAccent : (fg ?? pf.muted))),
    );

Widget _card({required Widget child, EdgeInsets? pad}) => Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: pad ?? const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pf.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pf.line.withValues(alpha: 0.7)),
      ),
      child: child,
    );

Widget _big(String value, String label, {Color? fg, double size = 24}) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value,
            style: TextStyle(
                fontSize: size, fontWeight: FontWeight.w800, color: fg ?? pf.ink)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 11, color: pf.muted)),
      ],
    );

Widget _nav(int active) {
  const labels = ['الرئيسية', 'البيع', 'المخزون', 'الفواتير', 'المزيد'];
  const icons = [
    Icons.home_outlined,
    Icons.point_of_sale_outlined,
    Icons.inventory_2_outlined,
    Icons.receipt_long_outlined,
    Icons.more_horiz_rounded,
  ];
  return Container(
    color: pf.surface,
    padding: const EdgeInsets.only(top: 8, bottom: 8),
    child: Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: SizedBox(
              height: 56,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    height: 30,
                    width: 56,
                    decoration: BoxDecoration(
                      color: i == active ? pf.tint : Colors.transparent,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(icons[i],
                        size: 19,
                        color: i == active ? pf.accent : pf.muted),
                  ),
                  const SizedBox(height: 3),
                  Text(labels[i],
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight:
                              i == active ? FontWeight.w600 : FontWeight.w400,
                          color: i == active ? pf.accent : pf.muted)),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

/// One row of the "needs him today" kind: what it is, why it is here, and the
/// one action that clears it, on the row itself.
Widget _workRow(String name, String why, String action,
    {Color? whyColor, IconData icon = Icons.add}) {
  return Container(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: pf.line.withValues(alpha: 0.6))),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: pf.ink)),
              const SizedBox(height: 3),
              Text(why,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: whyColor ?? pf.muted)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: pf.tint,
            borderRadius: BorderRadius.circular(Radii.button),
          ),
          child: Row(children: [
            Icon(icon, size: 14, color: pf.accent),
            const SizedBox(width: 5),
            Text(action,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: pf.accent)),
          ]),
        ),
      ],
    ),
  );
}

/// F1 — the page leads with the state of the stock as a whole.
Widget frameF1() => Column(
      children: [
        _top('المخزون', '$kItems صنف · اتحدّث النهارده ٩:٤٠ م'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: _search('دوّر باسم الصنف أو الباركود'),
        ),
        _card(
          pad: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('المخزون اللي عندك يساوي',
                  style: TextStyle(fontSize: 12, color: pf.muted)),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(kValue,
                      style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: pf.ink)),
                  const SizedBox(width: 6),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text('ج تكلفة',
                        style: TextStyle(fontSize: 12, color: pf.muted)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(height: 1, color: pf.line.withValues(alpha: 0.7)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _big(kSaleValue, 'لو اتباع كله', size: 17)),
                  Container(width: 1, height: 30, color: pf.line),
                  const SizedBox(width: 14),
                  Expanded(child: _big('620,840.00', 'مكسب متوقع', size: 17)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: _card(
                  pad: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _big('$kOut', 'خلص من الرف', fg: pf.danger, size: 22),
                      const SizedBox(height: 6),
                      Text('اطلبه النهارده',
                          style: TextStyle(fontSize: 10.5, color: pf.muted)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _card(
                  pad: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _big('$kLow', 'قرب يخلص', fg: kAmber, size: 22),
                      const SizedBox(height: 6),
                      Text('تحت حد الطلب',
                          style: TextStyle(fontSize: 10.5, color: pf.muted)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _card(
                  pad: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _big('$kExpiring', 'بينتهي', fg: pf.accent, size: 22),
                      const SizedBox(height: 6),
                      Text('خلال ٣ شهور',
                          style: TextStyle(fontSize: 10.5, color: pf.muted)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text('محتاج قرار النهارده',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: pf.ink)),
              const Spacer(),
              Text('١٣٣ صنف',
                  style: TextStyle(fontSize: 11.5, color: pf.accent)),
            ],
          ),
        ),
        const SizedBox(height: 6),
        _card(
          pad: EdgeInsets.zero,
          child: Column(
            children: [
              _workRow('أوجمنتين ١ جم ١٤ قرص', 'خلص · آخر ٣ فواتير بتبيعه',
                  'اطلب', whyColor: pf.danger),
              _workRow('كونجستال ٢٠ قرص', 'فاضل ٢ علبة · حد الطلب ٦',
                  'اطلب', whyColor: kAmber),
              _workRow('فولتارين جيل ٥٠ جم', 'بينتهي ٠٣/٢٧ · فاضل ١١',
                  'حرّك', whyColor: pf.accent, icon: Icons.swap_horiz),
              _workRow('زيرتك ١٠ مجم ١٠ قرص', 'فاضل ٦ علب · يتباع ٣ في اليوم',
                  'اطلب', whyColor: kAmber),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text('راكد ومش بيتباع',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: pf.ink)),
              const Spacer(),
              Text('٢,٣٠٦ صنف',
                  style: TextStyle(fontSize: 11.5, color: pf.muted)),
            ],
          ),
        ),
        const SizedBox(height: 2),
        _card(
          pad: EdgeInsets.zero,
          child: Column(
            children: [
              _workRow('بانادول إكسترا ٢٤', 'مش بيتباع من ٩٤ يوم · ٤٠ علبة',
                  'رجّع', whyColor: pf.muted, icon: Icons.undo),
              _workRow('أموكسيل ٥٠٠ كبسول', 'مش بيتباع من ١٤٠ يوم · ١٨ علبة',
                  'رجّع', whyColor: pf.muted, icon: Icons.undo),
            ],
          ),
        ),
        _nav(2),
      ],
    );

/// F2 — the page leads with the list: dense, scannable, the state on the row.
Widget frameF2() => Column(
      children: [
        _top('المخزون', '$kItems صنف · الظاهر ١٠'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: _search('اسم الصنف أو الباركود',
              trailing: Icon(Icons.filter_list, size: 18, color: pf.accent)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _chip('الكل ١٤,١٨٣', on: true),
              const SizedBox(width: 6),
              _chip('خلص ١٢', fg: pf.danger),
              const SizedBox(width: 6),
              _chip('قرب يخلص ٨٤', fg: kAmber),
              const SizedBox(width: 6),
              _chip('بينتهي ٣٧'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Container(
          color: pf.surface,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Row(
            children: [
              Text('الصنف',
                  style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: pf.muted)),
              const Spacer(),
              Text('الرصيد · الحالة · سعر العلبة',
                  style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: pf.muted)),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _dense('أوجمنتين ١ جم ١٤ قرص', 'أموكسيسيلين · كلافولانيك', '٠ علبة', 'خلص', pf.danger, '120.00'),
              _dense('كونجستال ٢٠ قرص', 'باراسيتامول مركّب', '٢ علبة', 'قرب يخلص', kAmber, '34.00'),
              _dense('فولتارين جيل ٥٠ جم', 'ديكلوفيناك', '١١ علبة', 'بينتهي ٠٣/٢٧', pf.accent, '95.00'),
              _dense('بانادول إكسترا ٢٤', 'باراسيتامول ٥٠٠', '٤٠ علبة', 'راكد ٩٤ يوم', pf.muted, '45.00'),
              _dense('أموكسيل ٥٠٠ كبسول', 'أموكسيسيلين', '١٨ علبة', 'راكد ١٤٠ يوم',
                  pf.muted, '60.00'),
              _dense('زيرتك ١٠ مجم ١٠ قرص', 'سيتريزين', '٦ علب', 'قرب يخلص', kAmber, '55.00'),
              _dense('بيتادين غرغرة ١٢٠ مل', 'بوفيدون أيودين', '٢٤ عبوة', 'تمام', pf.muted, '40.00'),
              _dense('كلاريتين ١٠ مجم', 'لوراتادين', '٣ علب', 'قرب يخلص', kAmber, '48.00'),
              _dense('سيبروفلوكساسين ٥٠٠', 'سيبروفلوكساسين', '٩ علب', 'تمام', pf.muted, '70.00'),
              _dense('فيتامين د ٥٠٠٠٠', 'كوليكالسيفيرول', '٧ علب', 'بينتهي ٠٥/٢٧', pf.accent, '150.00'),
            ],
          ),
        ),
        Container(
          color: pf.surface,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Text('الظاهر ١٠ من ١٤,١٨٣',
                  style: TextStyle(fontSize: 11.5, color: pf.muted)),
              const Spacer(),
              Text('جملتهم ٧,١٠٧.٠٠ ج',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: pf.ink)),
            ],
          ),
        ),
        _nav(2),
      ],
    );

Widget _dense(String name, String sub, String qty, String state, Color stateFg,
    String price) =>
    Container(
      padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
      decoration: BoxDecoration(
        color: pf.surface,
        border: Border(
            bottom: BorderSide(color: pf.line.withValues(alpha: 0.5))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: pf.ink)),
                const SizedBox(height: 2),
                Text(sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: pf.muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(qty,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: pf.ink)),
              const SizedBox(height: 2),
              Text(state,
                  style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: stateFg)),
            ],
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 58,
            child: Text(price,
                textAlign: TextAlign.end,
                style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: pf.muted)),
          ),
          const SizedBox(width: 2),
          Icon(Icons.more_vert, size: 16, color: pf.muted),
        ],
      ),
    );

/// F3 — the page leads with the work: a queue he clears, the list behind it.
Widget frameF3() => Column(
      children: [
        _top('شغل المخزون', '٩٦ + ٣٧ + ٢,٣٠٦ صنف مستنيينك · والباقي تمام'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: 92,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: pf.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: pf.line.withValues(alpha: 0.7)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('اطلب',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: pf.danger)),
                      const SizedBox(height: 4),
                      Text('٩٦ صنف',
                          style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: pf.ink)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  height: 92,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: pf.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: pf.line.withValues(alpha: 0.7)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('حرّك',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: pf.accent)),
                      const SizedBox(height: 4),
                      Text('٣٧ صنف',
                          style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: pf.ink)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  height: 92,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: pf.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: pf.line.withValues(alpha: 0.7)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('رجّع',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: pf.muted)),
                      const SizedBox(height: 4),
                      Text('٢,٣٠٦',
                          style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: pf.ink)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        _queueHead('اطلب من المورد', '٩٦', pf.danger),
        _queueRow('أوجمنتين ١ جم ١٤ قرص', 'خلص · يتباع ٤ علب في اليوم',
            'اطلب ١٢'),
        _queueRow('كونجستال ٢٠ قرص', 'فاضل ٢ · حد الطلب ٦', 'اطلب ٦'),
        _queueRow('زيرتك ١٠ مجم', 'فاضل ٦ · يتباع ٣ في اليوم', 'اطلب ٨'),
        _queueHead('حرّك قبل ما يخلص', '٣٧', pf.accent),
        _queueRow('فولتارين جيل ٥٠ جم', 'بينتهي ٠٣/٢٧ · ١١ علبة', 'حرّك'),
        _queueRow('فيتامين د ٥٠٠٠٠', 'بينتهي ٠٥/٢٧ · ٧ علب', 'حرّك'),
        _queueRow('أسبرين ٧٥ مجم ٣٠ قرص', 'بينتهي ٠٤/٢٧ · ٥ علب', 'حرّك'),
        _queueHead('رجّع للمورد', '٢,٣٠٦', pf.muted),
        _queueRow('بانادول إكسترا ٢٤', 'مش بيتباع من ٩٤ يوم · ٤٠ علبة', 'رجّع'),
        _queueRow('بيتادين غرغرة ١٢٠ مل', 'مش بيتباع من ١٢٠ يوم · ٢٤ عبوة',
            'رجّع'),
        const Spacer(),
        Container(
          color: pf.surface,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Text('كل المخزون ($kItems)',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: pf.accent)),
              const Spacer(),
              Text('قيمة $kValue ج',
                  style: TextStyle(fontSize: 11.5, color: pf.muted)),
            ],
          ),
        ),
        _nav(2),
      ],
    );

Widget _queueHead(String title, String count, Color fg) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Row(
        children: [
          Text(title,
              style: TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w700, color: pf.ink)),
          const SizedBox(width: 6),
          Text(count, style: TextStyle(fontSize: 12, color: fg)),
        ],
      ),
    );

Widget _queueRow(String name, String why, String action) => Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
      decoration: BoxDecoration(
        color: pf.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pf.line.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: pf.ink)),
                const SizedBox(height: 2),
                Text(why,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: pf.muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: pf.accent,
              borderRadius: BorderRadius.circular(Radii.button),
            ),
            child: Text(action,
                style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: pf.onAccent)),
          ),
        ],
      ),
    );
