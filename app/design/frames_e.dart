import 'package:flutter/material.dart';

import '../lib/theme/tokens.dart';

const Palette pe = kPalette;

Widget _head(String title, String sub) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        children: [
          Icon(Icons.arrow_back_ios_new, size: 16, color: pe.ink),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w700, color: pe.ink)),
              Text(sub, style: TextStyle(fontSize: 11, color: pe.muted)),
            ],
          ),
          const Spacer(),
          Icon(Icons.more_vert, size: 18, color: pe.muted),
        ],
      ),
    );

Widget _search(String hint) => Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: pe.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pe.line.withValues(alpha: 0.7)),
      ),
      child: Row(children: [
        Icon(Icons.search, size: 18, color: pe.muted),
        const SizedBox(width: 8),
        Text(hint, style: TextStyle(fontSize: 13, color: pe.muted)),
      ]),
    );

Widget _pill(String text, {bool on = false}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: on ? pe.accent : pe.surface,
        borderRadius: BorderRadius.circular(Radii.pill),
        border: on ? null : Border.all(color: pe.line),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: on ? pe.onAccent : pe.muted)),
    );

Widget _stateCard(String label, String value, Color fg, Color bg, bool on) =>
    Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(Radii.card),
          border: on ? Border.all(color: fg, width: 1.4) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800, color: fg)),
            Text(label, style: TextStyle(fontSize: 11, color: fg)),
          ],
        ),
      ),
    );

Widget _attn(String name, String price, String shelf, String state, Color edge,
        Color bg) =>
    Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: pe.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: pe.line.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 64,
            decoration: BoxDecoration(
              color: edge,
              borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(Radii.card)),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: pe.ink)),
                  const SizedBox(height: 2),
                  Text('$price · $shelf',
                      style: TextStyle(fontSize: 11.5, color: pe.muted)),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(Radii.pill),
                    ),
                    child: Text(state,
                        style: TextStyle(fontSize: 10.5, color: edge)),
                  ),
                ],
              ),
            ),
          ),
          Container(
            width: 34,
            height: 34,
            margin: const EdgeInsets.only(left: 8),
            decoration: BoxDecoration(
              color: pe.tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.add, size: 18, color: pe.accent),
          ),
          const SizedBox(width: 12),
        ],
      ),
    );

Widget _plain(String name, String price, String shelf, String stock) =>
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: pe.ink)),
                Text('$price · $shelf',
                    style: TextStyle(fontSize: 11, color: pe.muted)),
              ],
            ),
          ),
          Text(stock,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: pe.ink)),
        ],
      ),
    );

/// E1 — the state of the shelf first, the list second.
Widget frameE1() => Column(
      children: [
        _head('المخزون', '14,183 صنف · 24 محتاج انتباه'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: _search('ابحث بالاسم أو الباركود أو الكود'),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _stateCard('ناقص', '24', pe.danger, pe.hot, true),
              const SizedBox(width: 8),
              _stateCard('قرب يخلص', '61', pe.warn, pe.warm, false),
              const SizedBox(width: 8),
              _stateCard('قرب ينتهي', '18', pe.onWarm, pe.warm, false),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Text('محتاج انتباه',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: pe.muted)),
              const SizedBox(height: 6),
              _attn('كولشيسين 500مكجم 100 قرص', 'علبة 46.00', 'الرف B3',
                  'الرصيد 0 · آخر بيع ٢٥/١٢', pe.danger, pe.hot),
              _attn('فولتارين إيمولجيل', 'علبة 34.00', 'الرف A1',
                  'الرصيد 2 · آخر بيع ٢٤/١٢', pe.warn, pe.warm),
              _attn('أوجمنتين 1 جم', 'علبة 87.50', 'الرف C2',
                  'الرصيد 4 · آخر بيع ٢٥/١٢', pe.warn, pe.warm),
              const SizedBox(height: 12),
              Text('كل الأصناف',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: pe.muted)),
              const SizedBox(height: 6),
              _plain('أموكسيل 500 مجم', 'علبة 62.00', 'الرف A2', '24'),
              _plain('كتافلام 50 مجم', 'علبة 12.50', 'الرف D1', '31'),
              _plain('سيتال 500 مجم', 'علبة 9.00', 'الرف D2', '58'),
            ],
          ),
        ),
      ],
    );

Widget _result(String name, String barcode, String meta, String stock,
        Color stockColor) =>
    Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: pe.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: pe.line.withValues(alpha: 0.6)),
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
                        color: pe.ink)),
                const SizedBox(height: 2),
                Text(barcode,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: 11, color: pe.muted)),
                const SizedBox(height: 2),
                Text(meta, style: TextStyle(fontSize: 11, color: pe.muted)),
              ],
            ),
          ),
          Container(
            width: 44,
            padding: const EdgeInsets.symmetric(vertical: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: stockColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(stock,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: stockColor)),
          ),
        ],
      ),
    );

/// E2 — search is the screen; the catalogue is its result.
Widget frameE2() => Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: pe.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: pe.accent, width: 1.4),
                  ),
                  child: Row(children: [
                    Icon(Icons.search, size: 20, color: pe.accent),
                    const SizedBox(width: 8),
                    Text('كولشيسين',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: pe.ink)),
                    const Spacer(),
                    Icon(Icons.close, size: 16, color: pe.muted),
                  ]),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: pe.accent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child:
                    Icon(Icons.qr_code_scanner, size: 22, color: pe.onAccent),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _pill('الكل 3', on: true),
              const SizedBox(width: 6),
              _pill('ناقص 1'),
              const SizedBox(width: 6),
              _pill('قرب يخلص 1'),
              const SizedBox(width: 6),
              _pill('قرب ينتهي 1'),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _result('كولشيسين 500مكجم 100 قرص', '6221048001234',
                  'كود 4471 · علبة 46.00 · الرف B3', '0', pe.danger),
              _result('كولشيسين 0.5 مجم أقراص', '6221048009999',
                  'كود 9920 · علبة 51.00 · الرف B4', '12', pe.ink),
              _result('كولشيسين شراب 30 مل', '6221048007777',
                  'كود 1104 · علبة 63.00 · الرف C1', '7', pe.warn),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          decoration: BoxDecoration(
            color: pe.surface,
            border: Border(top: BorderSide(color: pe.line)),
          ),
          child: Row(
            children: [
              Text('3 نتايج',
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: pe.muted)),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: pe.tint,
                  borderRadius: BorderRadius.circular(Radii.pill),
                ),
                child: Row(children: [
                  Icon(Icons.add_box_outlined, size: 15, color: pe.accent),
                  const SizedBox(width: 5),
                  Text('صنف جديد',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: pe.accent)),
                ]),
              ),
            ],
          ),
        ),
      ],
    );

Widget _th(String text) => Text(text,
    textAlign: TextAlign.center,
    style: TextStyle(
        fontSize: 10.5, fontWeight: FontWeight.w700, color: pe.muted));

Widget _tr(String name, String price, String stock, String shelf,
        {required bool zebra, bool low = false}) =>
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
      color: zebra ? pe.tonal.withValues(alpha: 0.5) : null,
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: pe.ink)),
          ),
          Expanded(
            flex: 2,
            child: Text(price,
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 12, color: pe.muted)),
          ),
          Expanded(
            flex: 2,
            child: Text(stock,
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: low ? pe.danger : pe.ink)),
          ),
          Expanded(
            flex: 2,
            child: Text(shelf,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: pe.muted)),
          ),
        ],
      ),
    );

/// The one row being changed: the stepper appears on the row he touched.
Widget _editRow() => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      color: pe.tint,
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Text('أوجمنتين 1 جم',
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: pe.ink)),
          ),
          Expanded(
            flex: 2,
            child: Text('87.50',
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 12, color: pe.muted)),
          ),
          Expanded(
            flex: 4,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: pe.surface,
                      borderRadius: BorderRadius.circular(8)),
                  child: Icon(Icons.remove, size: 14, color: pe.accent),
                ),
                const SizedBox(width: 6),
                Text('4',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: pe.ink)),
                const SizedBox(width: 6),
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: pe.accent,
                      borderRadius: BorderRadius.circular(8)),
                  child: Icon(Icons.add, size: 14, color: pe.onAccent),
                ),
              ],
            ),
          ),
        ],
      ),
    );

/// E3 — a compact table with a sticky header and one editable row.
Widget frameE3() => Column(
      children: [
        _head('المخزون', '14,183 صنف'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: _search('ابحث أو امسح'),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: pe.tonal,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Text('مرتّب بـ:',
                  style: TextStyle(fontSize: 11, color: pe.muted)),
              const SizedBox(width: 6),
              _pill('الأقل رصيداً', on: true),
              const SizedBox(width: 6),
              _pill('الأقرب انتهاءً'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: pe.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            border: Border.all(color: pe.line.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              Expanded(flex: 5, child: _th('الصنف')),
              Expanded(flex: 2, child: _th('العلبة')),
              Expanded(flex: 2, child: _th('الرصيد')),
              Expanded(flex: 2, child: _th('الرف')),
            ],
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              border: Border.all(color: pe.line.withValues(alpha: 0.6)),
            ),
            child: Column(
              children: [
                _tr('كولشيسين 500', '46.00', '0', 'B3', zebra: false, low: true),
                _tr('فولتارين', '34.00', '2', 'A1', zebra: true, low: true),
                _editRow(),
                _tr('أموكسيل 500', '62.00', '24', 'A2', zebra: true),
                _tr('كتافلام 50', '12.50', '31', 'D1', zebra: false),
                _tr('سيتال 500', '9.00', '58', 'D2', zebra: true),
                _tr('فولتارين كريم', '46.00', '64', 'A1', zebra: false),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          decoration: BoxDecoration(
            color: pe.surface,
            border: Border(top: BorderSide(color: pe.line)),
          ),
          child: Row(
            children: [
              Text('24 صنف محتاج انتباه',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: pe.danger)),
              const Spacer(),
              Text('اعرضهم',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: pe.accent)),
            ],
          ),
        ),
      ],
    );
