import 'package:flutter/material.dart';

import '../lib/theme/tokens.dart';

/// Design frames, drawn with the app's own palette and type so what he sees is
/// what the screen will be. Nothing here is wired into the app.
const Palette p = kPalette;

Widget surface({required Widget child, Color? color}) => Container(
      color: color ?? p.app,
      child: child,
    );

Widget panel({required Widget child, EdgeInsets? padding, Color? color}) => Container(
      padding: padding ?? const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color ?? p.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: p.line.withValues(alpha: 0.6)),
      ),
      child: child,
    );

Widget rowMoney(String label, String value,
        {double size = 14,
        FontWeight weight = FontWeight.w600,
        Color? color,
        double labelSize = 12.5}) =>
    Row(
      children: [
        Text(label, style: TextStyle(fontSize: labelSize, color: p.muted)),
        const Spacer(),
        Text(value,
            textDirection: TextDirection.ltr,
            style: TextStyle(
                fontSize: size, fontWeight: weight, color: color ?? p.ink)),
      ],
    );

Widget chip(String text, {bool on = false}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: on ? p.accent : p.tint,
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: on ? p.onAccent : p.accent)),
    );

Widget key(int digit) => Container(
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.line.withValues(alpha: 0.7)),
      ),
      child: Text('$digit',
          style: TextStyle(
              fontSize: 19, fontWeight: FontWeight.w700, color: p.ink)),
    );

Widget keypad({double h = 42}) => Column(
      children: [
        for (final line in const [
          [1, 2, 3],
          [4, 5, 6],
          [7, 8, 9],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                for (final d in line) ...[
                  Expanded(child: key(d)),
                  if (d != 3) const SizedBox(width: 6),
                ],
              ],
            ),
          ),
        Row(
          children: [
            Expanded(
              child: Container(
                height: h,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.tint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.backspace_outlined, size: 15, color: p.accent),
                    const SizedBox(width: 4),
                    Text('مسح',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.accent)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(child: key(0)),
            const SizedBox(width: 6),
            Expanded(
              child: Container(
                height: h,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.line.withValues(alpha: 0.7)),
                ),
                child: Text('00',
                    style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: p.ink)),
              ),
            ),
          ],
        ),
      ],
    );

Widget field(String value, {String? hint}) => Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.centerRight,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(Radii.field),
        border: Border.all(color: p.accent, width: 1.4),
      ),
      child: Row(
        children: [
          Text(value,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w700, color: p.ink)),
          const Spacer(),
          Text(hint ?? 'جنيه', style: TextStyle(fontSize: 11, color: p.muted)),
        ],
      ),
    );

/// The sale screen behind everything: header, search, two lines, totals.
Widget saleBehind({bool dim = false}) {
  Widget line(String name, String price, String qty) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: panel(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: p.ink)),
                    const SizedBox(height: 2),
                    Text('شريط $price',
                        style: TextStyle(fontSize: 11.5, color: p.muted)),
                  ],
                ),
              ),
              Text(qty,
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700, color: p.ink)),
            ],
          ),
        ),
      );

  final content = Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        child: Row(
          children: [
            Icon(Icons.arrow_back_ios_new, size: 16, color: p.ink),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('بيع جديد',
                    style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: p.ink)),
                Text('3 أصناف',
                    style: TextStyle(fontSize: 11, color: p.muted)),
              ],
            ),
            const Spacer(),
            Icon(Icons.more_vert, size: 18, color: p.muted),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        child: Row(
          children: [
            Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: p.accent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(children: [
                Icon(Icons.qr_code_scanner, size: 18, color: p.onAccent),
                const SizedBox(width: 6),
                Text('سكان',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: p.onAccent)),
              ]),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.line.withValues(alpha: 0.7)),
                ),
                child: Row(children: [
                  Icon(Icons.search, size: 18, color: p.muted),
                  const SizedBox(width: 8),
                  Text('ابحث بالاسم أو الباركود',
                      style: TextStyle(fontSize: 13, color: p.muted)),
                ]),
              ),
            ),
          ],
        ),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              line('أوجمنتين 1 جم', '8.75', '2'),
              line('فولتارين إيمولجيل', '46.00', '1'),
              line('كتافلام 50 مجم', '12.50', '3'),
            ],
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: panel(
          child: Column(
            children: [
              rowMoney('الإجمالي', '175.00'),
              const SizedBox(height: 6),
              rowMoney('خصم على الفاتورة', '2.00', color: p.danger),
              Divider(height: 16, color: p.line),
              Row(children: [
                Text('المطلوب',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: p.ink)),
                const Spacer(),
                Text('173.00',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: p.ink)),
              ]),
            ],
          ),
        ),
      ),
    ],
  );

  if (!dim) return content;
  return Stack(
    children: [
      content,
      Positioned.fill(
        child: Container(color: Colors.black.withValues(alpha: 0.38)),
      ),
    ],
  );
}

/// A1 — الدفع as a compact sheet over the sale, the invoice still visible.
Widget frameA1() => Stack(
      children: [
        saleBehind(dim: true),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            height: 546,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            decoration: BoxDecoration(
              color: p.app,
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(Radii.sheet)),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 24,
                    offset: const Offset(0, -6)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.line,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text('الدفع النقدي',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: p.ink)),
                    const Spacer(),
                    Text('3 أصناف',
                        style: TextStyle(fontSize: 11.5, color: p.muted)),
                  ],
                ),
                const SizedBox(height: 10),
                panel(
                  color: p.tonal,
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Row(
                    children: [
                      Text('المطلوب',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: p.muted)),
                      const Spacer(),
                      Text('173.00',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1,
                              color: p.ink)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text('المستلم',
                        style: TextStyle(fontSize: 12.5, color: p.muted)),
                    const SizedBox(width: 10),
                    Expanded(child: field('200.00')),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: p.tint,
                    borderRadius: BorderRadius.circular(Radii.field),
                  ),
                  child: Row(
                    children: [
                      Text('الباقي',
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: p.accent)),
                      const Spacer(),
                      Text('27.00',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: p.accent)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    chip('50'),
                    const SizedBox(width: 6),
                    chip('100'),
                    const SizedBox(width: 6),
                    chip('200', on: true),
                    const SizedBox(width: 6),
                    chip('بالضبط'),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(child: keypad()),
                const SizedBox(height: 8),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: p.accent,
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(Radii.button)),
                    ),
                    onPressed: () {},
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('تم البيع · ',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: p.onAccent)),
                        Text('173.00',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: p.onAccent)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

/// A2 — the same content, inline at the foot of the sale screen, no overlay.
Widget frameA2() => Column(
      children: [
        Expanded(child: saleBehind()),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
            border: Border(top: BorderSide(color: p.line)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('الدفع',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: p.ink)),
                  const SizedBox(width: 8),
                  Text('173.00',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          color: p.ink)),
                  const Spacer(),
                  Text('الباقي 27.00',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: p.accent)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text('المستلم',
                      style: TextStyle(fontSize: 12.5, color: p.muted)),
                  const SizedBox(width: 10),
                  Expanded(child: field('200.00')),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  chip('50'),
                  chip('100'),
                  chip('200', on: true),
                  chip('بالضبط'),
                ],
              ),
              const SizedBox(height: 8),
              keypad(h: 40),
              const SizedBox(height: 8),
              SizedBox(
                height: 50,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radii.button)),
                  ),
                  onPressed: () {},
                  child: Text('تم البيع · 173.00',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: p.onAccent)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
