import 'package:flutter/material.dart';

import '../lib/theme/tokens.dart';

const Palette pd = kPalette;

Widget _ticketBody({
  required String number,
  required String date,
  required String time,
  required List<List<String>> lines,
  required String total,
  required String paid,
}) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            // The way out, at the far right and pointing the way the app's own
            // back control points. Swipe up and down belong to the tickets, so
            // the reel needs a door of its own.
            SizedBox(
              width: 44,
              height: 44,
              child: InkWell(
                onTap: () {},
                child: Icon(Icons.arrow_back_ios_new, size: 17, color: pd.ink),
              ),
            ),
            const Spacer(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('فاتورة $number',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: pd.ink)),
                Text('$date · $time',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: 11.5, color: pd.muted)),
              ],
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 44,
              height: 44,
              child: InkWell(
                onTap: () {},
                child: Icon(Icons.more_vert, size: 20, color: pd.ink),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          decoration: BoxDecoration(
            color: pd.surface,
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: pd.line.withValues(alpha: 0.6)),
          ),
          child: Column(
            children: [
              Text(total,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                      color: pd.ink)),
              const SizedBox(height: 2),
              Text('مدفوع نقداً · $paid',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontSize: 11.5, color: pd.muted)),
              const SizedBox(height: 14),
              Divider(height: 1, color: pd.line),
              const SizedBox(height: 10),
              for (final line in lines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(line[0],
                                style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: pd.ink)),
                            Text(line[1],
                                style: TextStyle(
                                    fontSize: 11, color: pd.muted)),
                          ],
                        ),
                      ),
                      Text(line[2],
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: pd.ink)),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Divider(height: 1, color: pd.line),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('الإجمالي',
                      style: TextStyle(fontSize: 13, color: pd.muted)),
                  const Spacer(),
                  Text(total,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: pd.ink)),
                ],
              ),
            ],
          ),
        ),
      ],
    );

Widget _actions() => Row(
      children: [
        for (final entry in const [
          ('طباعة', Icons.print_outlined),
          ('مشاركة', Icons.ios_share),
          ('صورة', Icons.image_outlined),
        ]) ...[
          Expanded(
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: pd.surface,
                borderRadius: BorderRadius.circular(Radii.button),
                border: Border.all(color: pd.line),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(entry.$2, size: 17, color: pd.ink),
                  const SizedBox(width: 6),
                  Text(entry.$1,
                      style: TextStyle(fontSize: 12.5, color: pd.ink)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ],
    );

Widget _where(String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: pd.ink.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Text(text,
          textDirection: TextDirection.ltr,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w700, color: pd.muted)),
    );

/// D1 — one ticket, full screen, paged like a reel.
Widget frameD1() => Stack(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: _ticketBody(
                      number: '49251',
                      date: '25/12/2026',
                      time: '18:55',
                      lines: const [
                        ['كولشيسين 500مكجم 100 قرص', 'علبة · 46.00', '46.00'],
                        ['فولتارين إيمولجيل', 'علبة · 34.00', '34.00'],
                        ['أوجمنتين 1 جم', '2 شريط · 8.75', '17.50'],
                      ],
                      total: '97.50',
                      paid: 'الباقي 2.50',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _actions(),
            ],
          ),
        ),
        Positioned(
          left: 10,
          top: 60,
          child: Column(
            children: [
              _where('1250 / 49250'),
              const SizedBox(height: 12),
              Icon(Icons.keyboard_arrow_up, size: 18, color: pd.line),
              const SizedBox(height: 4),
              Container(width: 3, height: 26, color: pd.accent),
              const SizedBox(height: 4),
              Icon(Icons.keyboard_arrow_down, size: 18, color: pd.line),
            ],
          ),
        ),
      ],
    );

/// D2 — mid-swipe: the tail of this ticket above, the head of the next below.
Widget frameD2() => Column(
      children: [
        Expanded(
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.bottomCenter,
              maxHeight: 900,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _ticketBody(
                  number: '49251',
                  date: '25/12/2026',
                  time: '18:55',
                  lines: const [
                    ['كولشيسين 500مكجم 100 قرص', 'علبة · 46.00', '46.00'],
                    ['فولتارين إيمولجيل', 'علبة · 34.00', '34.00'],
                  ],
                  total: '97.50',
                  paid: 'الباقي 2.50',
                ),
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          decoration: BoxDecoration(
            color: pd.surface,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 20,
                  offset: const Offset(0, -6)),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: pd.line, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('فاتورة 49250',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: pd.ink)),
                  const Spacer(),
                  Text('25/12/2026 · 17:40',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(fontSize: 11.5, color: pd.muted)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text('كولشيسين 500مكجم 100 قرص',
                      style: TextStyle(fontSize: 12.5, color: pd.muted)),
                  const Spacer(),
                  Text('46.00',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(fontSize: 12.5, color: pd.muted)),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Text('فولتارين إيمولجيل',
                      style: TextStyle(fontSize: 12.5, color: pd.muted)),
                  const Spacer(),
                  Text('34.00',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(fontSize: 12.5, color: pd.muted)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text('97.50',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: pd.ink)),
                  const Spacer(),
                  Text('كمّل السحب لفوق',
                      style: TextStyle(fontSize: 11, color: pd.muted)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
