import 'dart:convert';

import 'label_template.dart'
    show BarcodeSymbology, LabelAlign, LabelField, LabelFieldKind;


/// The old Arabic code page his program writes its text in, for the bytes that
/// are not plain ASCII: a design saved on his desktop keeps the pharmacy's name
/// and the phone line in it, and read as anything else they come out as boxes.
const List<int> _cp1256 = <int>[
  0x20AC, 0x067E, 0x201A, 0x0192, 0x201E, 0x2026, 0x2020, 0x2021,
  0x02C6, 0x2030, 0x0679, 0x2039, 0x0152, 0x0686, 0x0698, 0x0688,
  0x06AF, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014,
  0x06A9, 0x2122, 0x0691, 0x203A, 0x0153, 0x200C, 0x200D, 0x06BA,
  0x00A0, 0x060C, 0x00A2, 0x00A3, 0x00A4, 0x00A5, 0x00A6, 0x00A7,
  0x00A8, 0x00A9, 0x06BE, 0x00AB, 0x00AC, 0x00AD, 0x00AE, 0x00AF,
  0x00B0, 0x00B1, 0x00B2, 0x00B3, 0x00B4, 0x00B5, 0x00B6, 0x00B7,
  0x00B8, 0x00B9, 0x061B, 0x00BB, 0x00BC, 0x00BD, 0x00BE, 0x061F,
  0x06C1, 0x0621, 0x0622, 0x0623, 0x0624, 0x0625, 0x0626, 0x0627,
  0x0628, 0x0629, 0x062A, 0x062B, 0x062C, 0x062D, 0x062E, 0x062F,
  0x0630, 0x0631, 0x0632, 0x0633, 0x0634, 0x0635, 0x0636, 0x00D7,
  0x0637, 0x0638, 0x0639, 0x063A, 0x0640, 0x0641, 0x0642, 0x0643,
  0x00E0, 0x0644, 0x00E2, 0x0645, 0x0646, 0x0647, 0x0648, 0x00E7,
  0x00E8, 0x00E9, 0x00EA, 0x00EB, 0x0649, 0x064A, 0x00EE, 0x00EF,
  0x064B, 0x064C, 0x064D, 0x064E, 0x00F4, 0x064F, 0x0650, 0x00F7,
  0x0651, 0x00F9, 0x0652, 0x00FB, 0x00FC, 0x200E, 0x200F, 0x06D2,
];

/// One design file's text, with the Arabic bytes read as the encoding they
/// were written in.
String decodeDesignText(String raw) {
  final out = StringBuffer();
  for (final unit in raw.codeUnits) {
    if (unit < 0x80) {
      out.writeCharCode(unit);
    } else if (unit <= 0xFF) {
      out.writeCharCode(_cp1256[unit - 0x80]);
    } else {
      out.writeCharCode(unit);
    }
  }
  return out.toString();
}

/// The printer's own resolution, and the only honest way to turn the numbers
/// in a design file into dots: 203 dpi is 7.992 dots a millimetre, and a
/// point is a seventy-second of an inch.
const double kDotsPerCm = 203 / 2.54;
const double kDotsPerPt = 203 / 72;

/// One line of a PharmaFly label design: what it is, where it sits on the
/// sticker in centimetres, how big it is in points, and whether it is turned.
///
/// The file format is the one his own program reads and writes, so this is a
/// reading of that format rather than of one file: a design may carry any of
/// the eight element types, in any order, or leave any of them out.
class LabelDesignElement {
  const LabelDesignElement({
    required this.type,
    required this.xCm,
    required this.yCm,
    required this.align,
    required this.font,
    required this.sizePt,
    required this.bold,
    required this.angle,
    required this.sample,
  });

  /// The element's own type number in the file: 0 item name, 1 barcode,
  /// 2 pharmacy name, 3 price, 4 the PHO mark, 5 expiry, 6 the item's number,
  /// 7 the shop's phone line.
  final int type;

  /// Where the element starts, measured from the top-left of the sticker.
  final double xCm;
  final double yCm;

  /// 1 means centred across the sticker, 0 means it starts at [xCm].
  final int align;

  /// The family his program asks for. It is kept as a reading of the file;
  /// the label is drawn in the app's own Arabic face, which is the only one
  /// that can be shipped.
  final String font;

  /// Type size in points for a line, bar height in points for the barcode.
  final double sizePt;

  final bool bold;

  /// 0 upright, 90 turned a quarter, 91 the same turn with the tiny slant
  /// his price column carries.
  final int angle;

  /// What his program shows in the editor. The app draws the real item here.
  final String sample;

  /// Which line of ours this is. Null for a type this build does not draw,
  /// which the import reports rather than dropping in silence.
  LabelFieldKind? get kind => switch (type) {
        0 => LabelFieldKind.itemName,
        1 => LabelFieldKind.barcode,
        2 => LabelFieldKind.pharmacy,
        3 => LabelFieldKind.price,
        4 => LabelFieldKind.freeText,
        5 => LabelFieldKind.expiry,
        6 => LabelFieldKind.code,
        7 => LabelFieldKind.freeText,
        _ => null,
      };

  /// The symbology the file asks for. Interleaved 2 of 5 is what his own
  /// software prints; the rest are read in case a design asks for them.
  BarcodeSymbology get symbology {
    final name = font.toUpperCase().replaceAll(' ', '');
    if (name.contains('I2OF5') || name.contains('ITF') || name.contains('2OF5')) {
      return BarcodeSymbology.itf;
    }
    if (name.contains('EAN')) return BarcodeSymbology.ean13;
    if (name.contains('39')) return BarcodeSymbology.code39;
    return BarcodeSymbology.code128;
  }

  bool get turned => angle % 360 == 90 || angle % 360 == 270 || angle == 91;

  /// The same element as one of the app's own lines, so every screen that
  /// lists or edits a template keeps working on an imported design.
  LabelField asField() => LabelField(
        kind: kind ?? LabelFieldKind.freeText,
        visible: kind != null,
        fontSize: sizePt * kDotsPerPt,
        align: align == 1 ? LabelAlign.center : LabelAlign.start,
        text: sample,
        height: (sizePt * kDotsPerPt).round(),
        symbology: symbology,
        quietZone: 4,
        showText: false,
      );

  LabelDesignElement copyWith({double? xCm, double? yCm, double? sizePt}) =>
      LabelDesignElement(
        type: type,
        xCm: xCm ?? this.xCm,
        yCm: yCm ?? this.yCm,
        align: align,
        font: font,
        sizePt: sizePt ?? this.sizePt,
        bold: bold,
        angle: angle,
        sample: sample,
      );

  Map<String, dynamic> toJson() => {
        'type': type,
        'x': xCm,
        'y': yCm,
        'align': align,
        'font': font,
        'size': sizePt,
        'bold': bold,
        'angle': angle,
        'sample': sample,
      };

  static LabelDesignElement fromJson(Map<String, dynamic> json) =>
      LabelDesignElement(
        type: (json['type'] as num?)?.toInt() ?? 0,
        xCm: (json['x'] as num?)?.toDouble() ?? 0,
        yCm: (json['y'] as num?)?.toDouble() ?? 0,
        align: (json['align'] as num?)?.toInt() ?? 0,
        font: (json['font'] as String?) ?? '',
        sizePt: (json['size'] as num?)?.toDouble() ?? 8,
        bold: json['bold'] == true,
        angle: (json['angle'] as num?)?.toInt() ?? 0,
        sample: (json['sample'] as String?) ?? '',
      );
}

/// A whole label design as his program writes it: the sticker, the page it is
/// cut from, and the lines on it.
///
/// A page can carry more than one sticker — his own is a 4.1 × 2.8 cm page with
/// two 38 × 12.5 mm stickers on it — so the counts and the gaps are part of the
/// design, not a detail of the printer.
class LabelDesign {
  const LabelDesign({
    required this.name,
    required this.widthCm,
    required this.heightCm,
    required this.topMarginCm,
    required this.leftMarginCm,
    required this.hGapCm,
    required this.vGapCm,
    required this.columns,
    required this.rows,
    required this.pageWidthCm,
    required this.pageHeightCm,
    required this.elements,
    this.unknownTypes = const [],
  });

  final String name;
  final double widthCm;
  final double heightCm;
  final double topMarginCm;
  final double leftMarginCm;
  final double hGapCm;
  final double vGapCm;

  /// How many stickers one printed page carries, across and down.
  final int columns;
  final int rows;
  final double pageWidthCm;
  final double pageHeightCm;

  final List<LabelDesignElement> elements;

  /// Element type numbers the file used that this build cannot draw.
  final List<int> unknownTypes;

  int get widthDots => (widthCm * kDotsPerCm).round();
  int get heightDots => (heightCm * kDotsPerCm).round();
  int get pageWidthDots => (pageWidthCm * kDotsPerCm).round();
  int get pageHeightDots => (pageHeightCm * kDotsPerCm).round();

  int get widthMm => (widthCm * 10).round();
  double get heightMm => heightCm * 10;

  /// The white space between one sticker and the next, in millimetres, read
  /// out of the file's own page: the page holds [rows] stickers down, so one
  /// cell is the page height over the rows, and the gap is what is left of the
  /// cell after the sticker. His page is 2.8 cm with two rows over a 1.25 cm
  /// label, so a cell is 1.4 cm and the gap is 1.5 mm.
  double get derivedGapMm {
    final down = rows < 1 ? 1 : rows;
    final cell = pageHeightCm / down;
    final gap = (cell - heightCm) * 10;
    // Halves are the resolution of a ruler: 1.4 - 1.25 is 1.4999999 in binary.
    final rounded = (gap * 2).round() / 2;
    return rounded > 0 ? rounded : 0;
  }

  /// Stickers to a page: the printer feeds a whole page per job.
  int get perPage => rows < 1 ? 1 : rows;

  LabelDesignElement? elementOf(LabelFieldKind kind) {
    for (final element in elements) {
      if (element.kind == kind) return element;
    }
    return null;
  }

  bool get hasBarcode => elementOf(LabelFieldKind.barcode) != null;

  /// Every element as one of the app's own lines, in the file's order.
  List<LabelField> asFields() => [for (final element in elements) element.asField()];

  /// Where the sticker's top-left corner sits on the page, for one slot of the
  /// grid.
  (double, double) slotOrigin(int index) {
    final columns = this.columns < 1 ? 1 : this.columns;
    final col = index % columns;
    final row = index ~/ columns;
    return (
      leftMarginCm + col * (widthCm + hGapCm),
      topMarginCm + row * (heightCm + vGapCm),
    );
  }

  LabelDesign copyWith({List<LabelDesignElement>? elements}) => LabelDesign(
        name: name,
        widthCm: widthCm,
        heightCm: heightCm,
        topMarginCm: topMarginCm,
        leftMarginCm: leftMarginCm,
        hGapCm: hGapCm,
        vGapCm: vGapCm,
        columns: columns,
        rows: rows,
        pageWidthCm: pageWidthCm,
        pageHeightCm: pageHeightCm,
        elements: elements ?? this.elements,
        unknownTypes: unknownTypes,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'widthCm': widthCm,
        'heightCm': heightCm,
        'topMarginCm': topMarginCm,
        'leftMarginCm': leftMarginCm,
        'hGapCm': hGapCm,
        'vGapCm': vGapCm,
        'columns': columns,
        'rows': rows,
        'pageWidthCm': pageWidthCm,
        'pageHeightCm': pageHeightCm,
        'unknownTypes': unknownTypes,
        'elements': [for (final element in elements) element.toJson()],
      };

  static LabelDesign fromJson(Map<String, dynamic> json) => LabelDesign(
        name: (json['name'] as String?) ?? '',
        widthCm: (json['widthCm'] as num?)?.toDouble() ?? 3.8,
        heightCm: (json['heightCm'] as num?)?.toDouble() ?? 1.25,
        topMarginCm: (json['topMarginCm'] as num?)?.toDouble() ?? 0,
        leftMarginCm: (json['leftMarginCm'] as num?)?.toDouble() ?? 0,
        hGapCm: (json['hGapCm'] as num?)?.toDouble() ?? 0,
        vGapCm: (json['vGapCm'] as num?)?.toDouble() ?? 0,
        columns: (json['columns'] as num?)?.toInt() ?? 1,
        rows: (json['rows'] as num?)?.toInt() ?? 1,
        pageWidthCm: (json['pageWidthCm'] as num?)?.toDouble() ?? 3.8,
        pageHeightCm: (json['pageHeightCm'] as num?)?.toDouble() ?? 1.25,
        unknownTypes: [
          for (final type in (json['unknownTypes'] as List? ?? const []))
            (type as num).toInt()
        ],
        elements: [
          for (final element in (json['elements'] as List? ?? const []))
            LabelDesignElement.fromJson(element as Map<String, dynamic>)
        ],
      );

  /// The design written back out as the file his own program reads: the same
  /// twelve-value header and one line per element, in the same units, so what
  /// he tuned here can leave the app.
  String toFld() {
    final buffer = StringBuffer()
      ..write([
        name.isEmpty ? 'design' : name,
        _cm(widthCm),
        _cm(heightCm),
        _cm(topMarginCm),
        _cm(leftMarginCm),
        _cm(hGapCm),
        _cm(vGapCm),
        '$columns',
        '$rows',
        _cm(pageWidthCm),
        _cm(pageHeightCm),
        '1',
      ].join(':=:'))
      ..write('\r\n');
    for (final element in elements) {
      buffer.write([
        '${element.type}',
        _cm(element.xCm),
        _cm(element.yCm),
        '${element.align}',
        element.font,
        _cm(element.sizePt),
        element.bold ? 'True' : 'False',
        '${element.angle}',
        element.sample,
      ].join(':=:'));
      buffer.write('\r\n');
    }
    return buffer.toString();
  }

  /// A number the way the file writes it: no trailing zeros, a dot for the
  /// decimal point.
  static String _cm(double value) {
    final text = value.toStringAsFixed(3);
    return text
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }

  /// A design file straight off the phone, in whichever of the two encodings
  /// it happens to be in: plain text, or his program's old Arabic code page.
  static LabelDesign? fromBytes(List<int> bytes, {String fileName = ''}) {
    String raw;
    try {
      raw = utf8.decode(bytes);
    } on FormatException {
      raw = decodeDesignText(String.fromCharCodes(bytes));
    }
    return parse(raw, fileName: fileName);
  }

  /// Reads one `.fld` file exactly as his program writes it: a header line of
  /// twelve values and one line per element of ten.
  ///
  /// [fileName] is used for the design's name when the header's own name is in
  /// the old Arabic encoding and cannot be read as text, which is the normal
  /// case for a design he named himself.
  static LabelDesign? parse(String raw, {String fileName = ''}) {
    final lines = raw
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    if (lines.isEmpty) return null;
    final head = lines.first.split(':=:');
    if (head.length < 12) return null;
    final width = _num(head[1]);
    final height = _num(head[2]);
    if (width == null || height == null || width <= 0 || height <= 0) {
      return null;
    }
    final elements = <LabelDesignElement>[];
    final unknown = <int>[];
    for (final line in lines.skip(1)) {
      // Nine values: type, x, y, alignment, font, size, bold, angle, sample.
      final parts = line.split(':=:');
      if (parts.length < 9) continue;
      final type = int.tryParse(parts[0].trim());
      final x = _num(parts[1]);
      final y = _num(parts[2]);
      if (type == null || x == null || y == null) continue;
      final element = LabelDesignElement(
        type: type,
        xCm: x,
        yCm: y,
        align: int.tryParse(parts[3].trim()) ?? 0,
        font: parts[4].trim(),
        sizePt: _num(parts[5]) ?? 8,
        bold: parts[6].trim().toLowerCase() == 'true',
        angle: int.tryParse(parts[7].trim()) ?? 0,
        // Anything after the ninth separator is the sample itself, which can
        // hold a separator of its own.
        sample: parts.skip(8).join(':=:').trim(),
      );
      if (element.kind == null) {
        unknown.add(type);
        continue;
      }
      elements.add(element);
    }
    final pageWidth = _num(head[9]) ?? width;
    final pageHeight = _num(head[10]) ?? height;
    return LabelDesign(
      name: _readable(head[0], fileName),
      widthCm: width,
      heightCm: height,
      topMarginCm: _num(head[3]) ?? 0,
      leftMarginCm: _num(head[4]) ?? 0,
      hGapCm: _num(head[5]) ?? 0,
      vGapCm: _num(head[6]) ?? 0,
      columns: int.tryParse(head[7].trim()) ?? 1,
      rows: int.tryParse(head[8].trim()) ?? 1,
      pageWidthCm: pageWidth <= 0 ? width : pageWidth,
      pageHeightCm: pageHeight <= 0 ? height : pageHeight,
      elements: elements,
      unknownTypes: unknown,
    );
  }

  /// The design's name as text he can read. The header keeps it in the old
  /// Arabic encoding, so when it is not valid text the file's own name is the
  /// honest reading.
  static String _readable(String header, String fileName) {
    final name = header.trim();
    final clean = name.isNotEmpty &&
        !name.contains('\uFFFD') &&
        name.runes.every((rune) => rune >= 32);
    if (clean) return name;
    var fallback = fileName.split(RegExp(r'[/\\]')).last;
    fallback = fallback.replaceAll(RegExp(r'\.fld$', caseSensitive: false), '');
    fallback = fallback.replaceAll(RegExp(r'-[0-9a-f]{8}.*$'), '');
    return fallback.trim();
  }

  static double? _num(String value) =>
      double.tryParse(value.trim().replaceAll(',', '.'));
}
