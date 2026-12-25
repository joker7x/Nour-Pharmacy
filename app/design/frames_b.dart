import 'package:flutter/material.dart';

import '../lib/theme/tokens.dart';
import 'frames_a.dart';

const Palette pb = kPalette;

Widget head(String title, String sub) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        children: [
          Icon(Icons.arrow_back_ios_new, size: 16, color: pb.ink),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w700, color: pb.ink)),
              Text(sub, style: TextStyle(fontSize: 11, color: pb.muted)),
            ],
          ),
          const Spacer(),
          Icon(Icons.more_vert, size: 18, color: pb.muted),
        ],
      ),
    );

Widget moveRow(String time, String name, String amount,
        {bool out = false, String? balance, bool strong = false}) =>
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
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
                        fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
                        color: pb.ink)),
                if (balance != null)
                  Text('الرصيد $balance',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(fontSize: 10.5, color: pb.muted)),
              ],
            ),
          ),
          Text(amount,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: out ? pb.danger : pb.accent)),
          SizedBox(
            width: 40,
            child: Text(time,
                textAlign: TextAlign.left,
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 10.5, color: pb.muted)),
          ),
        ],
      ),
    );

/// B1 — a drawer card at the top, the movement under it, one sticky bar.
Widget frameB1() => Column(
      children: [
        head('الخزنة والوردية', 'وردية ٣ · ٢٥/١٢/٢٠٢٦'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                decoration: BoxDecoration(
                  color: pb.accent,
                  borderRadius: BorderRadius.circular(Radii.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('المفروض في الدرج',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: pb.onAccent.withValues(alpha: 0.85))),
                    const SizedBox(height: 4),
                    Text('4,057.99',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.2,
                            color: pb.onAccent)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _mini('بداية', '500.00'),
                        const SizedBox(width: 18),
                        _mini('داخل', '5,120.00'),
                        const SizedBox(width: 18),
                        _mini('خارج', '1,562.01'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('الحركة',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: pb.ink)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: pb.tint,
                      borderRadius: BorderRadius.circular(Radii.pill),
                    ),
                    child: Row(children: [
                      Icon(Icons.add, size: 15, color: pb.accent),
                      const SizedBox(width: 4),
                      Text('مصروف',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: pb.accent)),
                    ]),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              panel(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Column(
                  children: [
                    moveRow('٠٩:٠٠', 'بداية الوردية', '500.00', balance: '500.00'),
                    Divider(height: 1, color: pb.line),
                    moveRow('١٠:١٢', 'فاتورة بيع 49248', '173.00',
                        balance: '673.00'),
                    moveRow('١١:٤٠', 'فاتورة بيع 49249', '2,480.00',
                        balance: '3,153.00'),
                    moveRow('١٣:٠٥', 'فاتورة بيع 49250', '2,467.00',
                        balance: '5,620.00'),
                    moveRow('١٤:٢٠', 'مصروف · كهربا', '−1,200.00',
                        out: true, balance: '4,420.00'),
                    moveRow('١٨:٥٥', 'فاتورة بيع 49251', '123.50',
                        balance: '4,543.50'),
                    moveRow('١٩:٣٠', 'مرتجع فاتورة 49244', '−485.51',
                        out: true, balance: '4,057.99', strong: true),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          decoration: BoxDecoration(
            color: pb.surface,
            border: Border(top: BorderSide(color: pb.line)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Text('العدّ الفعلي',
                      style: TextStyle(fontSize: 12.5, color: pb.muted)),
                  const SizedBox(width: 10),
                  Expanded(child: field('4,000.00')),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('الفرق',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: pb.ink)),
                  const SizedBox(width: 8),
                  Text('−57.99',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: pb.danger)),
                  const Spacer(),
                  SizedBox(
                    width: 116,
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: pb.accent,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(Radii.button)),
                      ),
                      onPressed: () {},
                      child: Text('اقفل الوردية',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: pb.onAccent)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

Widget _mini(String label, String value) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 10.5, color: pb.onAccent.withValues(alpha: 0.8))),
        Text(value,
            textDirection: TextDirection.ltr,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: pb.onAccent)),
      ],
    );

/// B2 — two columns: what came in, what went out, side by side.
Widget frameB2() => Column(
      children: [
        head('الخزنة', 'وردية ٣ · ٢٥/١٢/٢٠٢٦'),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: pb.tonal,
            borderRadius: BorderRadius.circular(Radii.card),
          ),
          child: Row(
            children: [
              _figure('بداية', '500.00'),
              _arrow(),
              _figure('داخل', '5,120.00'),
              _arrow(),
              _figure('خارج', '1,562.01'),
              _arrow(),
              _figure('المفروض', '4,057.99', strong: true),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      _columnHead('داخل', pb.accent),
                      const SizedBox(height: 6),
                      panel(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 2),
                        child: Column(children: [
                          moveRow('١٠:١٢', 'فاتورة 49248', '173.00'),
                          moveRow('١١:٤٠', 'فاتورة 49249', '2,480.00'),
                          moveRow('١٣:٠٥', 'فاتورة 49250', '2,467.00'),
                        ]),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    children: [
                      _columnHead('خارج', pb.danger),
                      const SizedBox(height: 6),
                      panel(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 2),
                        child: Column(children: [
                          moveRow('١٤:٢٠', 'كهربا', '−1,200.00', out: true),
                          moveRow('١٩:٣٠', 'مرتجع 49244', '−485.51', out: true),
                        ]),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: OutlinedButton.icon(
                          onPressed: () {},
                          icon: Icon(Icons.add, size: 16, color: pb.accent),
                          label: Text('مصروف جديد',
                              style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: pb.accent)),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: pb.accent),
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(Radii.button)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          decoration: BoxDecoration(
            color: pb.surface,
            border: Border(top: BorderSide(color: pb.line)),
          ),
          child: Row(
            children: [
              Expanded(child: field('4,000.00', hint: 'العدّ')),
              const SizedBox(width: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: pb.hot,
                  borderRadius: BorderRadius.circular(Radii.field),
                ),
                child: Column(
                  children: [
                    Text('الفرق',
                        style:
                            TextStyle(fontSize: 10, color: pb.onHot)),
                    Text('−57.99',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: pb.onHot)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 96,
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: pb.accent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radii.button)),
                  ),
                  onPressed: () {},
                  child: Text('إقفال',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: pb.onAccent)),
                ),
              ),
            ],
          ),
        ),
      ],
    );

Widget _figure(String label, String value, {bool strong = false}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: pb.muted)),
        Text(value,
            textDirection: TextDirection.ltr,
            style: TextStyle(
                fontSize: strong ? 15 : 13,
                fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                color: strong ? pb.ink : pb.ink.withValues(alpha: 0.85))),
      ],
    );

Widget _arrow() => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Icon(Icons.arrow_back, size: 12, color: pb.muted),
    );

Widget _columnHead(String text, Color color) => Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Text(text,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w700, color: color)),
    );

/// B3 — a statement: one column, the balance running in the margin.
Widget frameB3() => Column(
      children: [
        head('كشف الخزنة', '٢٥ ديسمبر · وردية ٣'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            children: [
              panel(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('بداية الوردية',
                            style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: pb.ink)),
                        const Spacer(),
                        Text('500.00',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: pb.ink)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Divider(height: 1, color: pb.line),
                    const SizedBox(height: 4),
                    _group('الصبح'),
                    moveRow('١٠:١٢', 'فاتورة بيع 49248', '+173.00',
                        balance: '673.00'),
                    moveRow('١١:٤٠', 'فاتورة بيع 49249', '+2,480.00',
                        balance: '3,153.00'),
                    _group('بعد الضهر'),
                    moveRow('١٣:٠٥', 'فاتورة بيع 49250', '+2,467.00',
                        balance: '5,620.00'),
                    moveRow('١٤:٢٠', 'كهربا · مصروف', '−1,200.00',
                        out: true, balance: '4,420.00'),
                    _group('بالليل'),
                    moveRow('١٨:٥٥', 'فاتورة بيع 49251', '+123.50',
                        balance: '4,543.50'),
                    moveRow('١٩:٣٠', 'مرتجع فاتورة 49244', '−485.51',
                        out: true, balance: '4,057.99'),
                    const SizedBox(height: 6),
                    Divider(height: 1, color: pb.line),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text('المفروض في الدرج',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: pb.ink)),
                        const Spacer(),
                        Text('4,057.99',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: pb.ink)),
                      ],
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          decoration: BoxDecoration(
            color: pb.surface,
            border: Border(top: BorderSide(color: pb.line)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Text('العدّ الفعلي',
                      style: TextStyle(fontSize: 12.5, color: pb.muted)),
                  const SizedBox(width: 10),
                  Expanded(child: field('4,000.00')),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: pb.hot,
                      borderRadius: BorderRadius.circular(Radii.field),
                    ),
                    child: Text('−57.99',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: pb.onHot)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () {},
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: pb.line),
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(Radii.button)),
                        ),
                        child: Text('مصروف +',
                            style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: pb.ink)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: () {},
                        style: FilledButton.styleFrom(
                          backgroundColor: pb.accent,
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(Radii.button)),
                        ),
                        child: Text('اقفل الوردية',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: pb.onAccent)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

Widget _group(String label) => Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 2),
      child: Text(label,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: pb.muted,
              letterSpacing: 0.4)),
    );
