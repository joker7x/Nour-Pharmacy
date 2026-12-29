import 'dart:convert';

import 'barcode_fit.dart';
import 'label_design.dart';

/// One line on the label: what it is, how big, where it sits, and whether it
/// prints at all. He asked for full control over the label, so the label is
/// this list rather than a fixed drawing.
enum LabelFieldKind {
  pharmacy,
  itemName,
  price,
  barcode,
  expiry,
  batch,
  code,
  freeText
}

enum LabelAlign { start, center, end }

/// What the bar carries, and which way it is drawn. He asked for radical
/// control over the barcode, so it is not one fixed thing any more.
enum BarcodeEncode { itemBarcode, itemCode, composite, price, name, custom }

/// What a bar can be drawn in. Interleaved 2 of 5 is first because that is
/// what his own label software prints and what his scanner is tuned to.
enum BarcodeSymbology { itf, code128, ean13, code39 }


/// The names a saved template is written with. They are spelled out here on
/// purpose: a template outlives a build, and a build that renames its own
/// identifiers (an obfuscated release, or a plain rename in the source) must
/// still read the sticker he set up. Reading accepts both these names and the
/// old identifier spelling, so nothing saved before this existed is lost.
const Map<String, LabelFieldKind> _kindsByWire = {
  'pharmacy': LabelFieldKind.pharmacy,
  'itemName': LabelFieldKind.itemName,
  'price': LabelFieldKind.price,
  'barcode': LabelFieldKind.barcode,
  'expiry': LabelFieldKind.expiry,
  'batch': LabelFieldKind.batch,
  'code': LabelFieldKind.code,
  'freeText': LabelFieldKind.freeText,
};

const Map<String, LabelAlign> _alignsByWire = {
  'start': LabelAlign.start,
  'center': LabelAlign.center,
  'end': LabelAlign.end,
};

const Map<String, BarcodeEncode> _encodesByWire = {
  'itemBarcode': BarcodeEncode.itemBarcode,
  'itemCode': BarcodeEncode.itemCode,
  'composite': BarcodeEncode.composite,
  'price': BarcodeEncode.price,
  'name': BarcodeEncode.name,
  'custom': BarcodeEncode.custom,
};

const Map<String, BarcodeSymbology> _symbologiesByWire = {
  'itf': BarcodeSymbology.itf,
  'code128': BarcodeSymbology.code128,
  'ean13': BarcodeSymbology.ean13,
  'code39': BarcodeSymbology.code39,
};

/// The old spelling of a value that has been renamed since, so a template
/// saved by an older build still lands on the same setting.
const Map<String, String> _kindAliases = {};
const Map<String, String> _encodeAliases = {};

const Map<LabelFieldKind, String> _kindWireOut = {
  LabelFieldKind.pharmacy: 'pharmacy',
  LabelFieldKind.itemName: 'itemName',
  LabelFieldKind.price: 'price',
  LabelFieldKind.barcode: 'barcode',
  LabelFieldKind.expiry: 'expiry',
  LabelFieldKind.batch: 'batch',
  LabelFieldKind.code: 'code',
  LabelFieldKind.freeText: 'freeText',
};

const Map<LabelAlign, String> _alignWireOut = {
  LabelAlign.start: 'start',
  LabelAlign.center: 'center',
  LabelAlign.end: 'end',
};

const Map<BarcodeEncode, String> _encodeWireOut = {
  BarcodeEncode.itemBarcode: 'itemBarcode',
  BarcodeEncode.itemCode: 'itemCode',
  BarcodeEncode.composite: 'composite',
  BarcodeEncode.price: 'price',
  BarcodeEncode.name: 'name',
  BarcodeEncode.custom: 'custom',
};

const Map<BarcodeSymbology, String> _symbologyWireOut = {
  BarcodeSymbology.itf: 'itf',
  BarcodeSymbology.code128: 'code128',
  BarcodeSymbology.ean13: 'ean13',
  BarcodeSymbology.code39: 'code39',
};

T _readWire<T>(
  Object? raw,
  Map<String, T> byWire,
  Map<String, String> aliases,
  T fallback,
) {
  final text = raw is String ? raw.trim() : '';
  if (text.isEmpty) return fallback;
  final direct = byWire[text];
  if (direct != null) return direct;
  final alias = aliases[text];
  if (alias != null) return byWire[alias] ?? fallback;
  // The identifier spelling: same names today, but this keeps an older file
  // readable if the enum is ever renamed.
  for (final entry in byWire.entries) {
    if (entry.key.toLowerCase() == text.toLowerCase()) return entry.value;
  }
  return fallback;
}

class LabelField {
  const LabelField({
    required this.kind,
    this.visible = true,
    this.fontSize = 17,
    this.align = LabelAlign.center,
    this.text = '',
    this.height = 46,
    this.encode = BarcodeEncode.itemBarcode,
    this.symbology = BarcodeSymbology.code128,
    this.quietZone = 7,
    this.showText = true,
    this.x,
    this.y,
  });

  final LabelFieldKind kind;
  final bool visible;

  /// Type size in printer dots. 8 dots is a millimetre at 203 dpi.
  final double fontSize;
  final LabelAlign align;

  /// Only for [LabelFieldKind.freeText]: the words he typed.
  final String text;

  /// Only for the barcode: how tall the bars are, in dots, what they carry,
  /// which symbology draws them, how much white stands either side, and
  /// whether the printer writes the code under them.
  final int height;
  final BarcodeEncode encode;
  final BarcodeSymbology symbology;
  final int quietZone;
  final bool showText;

  /// Where he dragged this field on the sticker, in printer dots from the
  /// label's top-left. Null means it has never been dragged and the layout
  /// places it exactly where it has always been placed - a sticker he saved
  /// before this existed does not move under him.
  final int? x;
  final int? y;

  /// True when he has put this field somewhere himself.
  bool get placed => x != null && y != null;

  LabelField copyWith({
    bool? visible,
    double? fontSize,
    LabelAlign? align,
    String? text,
    int? height,
    BarcodeEncode? encode,
    BarcodeSymbology? symbology,
    int? quietZone,
    bool? showText,
    int? x,
    int? y,
  }) =>
      LabelField(
        kind: kind,
        visible: visible ?? this.visible,
        fontSize: fontSize ?? this.fontSize,
        align: align ?? this.align,
        text: text ?? this.text,
        height: height ?? this.height,
        encode: encode ?? this.encode,
        symbology: symbology ?? this.symbology,
        quietZone: quietZone ?? this.quietZone,
        showText: showText ?? this.showText,
      );

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'visible': visible,
        'fontSize': fontSize,
        'align': align.name,
        'text': text,
        'height': height,
        'encode': encode.name,
        'symbology': symbology.name,
        // Written twice on purpose. The plain keys above are what the older
        // files carry; these are literal strings that do not move when the
        // identifiers are renamed or the build is obfuscated.
        'kindWire': _kindWireOut[kind],
        'alignWire': _alignWireOut[align],
        'encodeWire': _encodeWireOut[encode],
        'symbologyWire': _symbologyWireOut[symbology],
        'quietZone': quietZone,
        'showText': showText,
        if (x != null) 'x': x,
        if (y != null) 'y': y,
      };

  static LabelField fromJson(Map<String, dynamic> json) => LabelField(
        kind: _readWire(json['kindWire'] ?? json['kind'], _kindsByWire,
            _kindAliases, LabelFieldKind.itemName),
        visible: json['visible'] != false,
        fontSize: (json['fontSize'] as num?)?.toDouble() ?? 17,
        align: _readWire(json['alignWire'] ?? json['align'], _alignsByWire,
            const {}, LabelAlign.center),
        text: (json['text'] as String?) ?? '',
        height: (json['height'] as num?)?.toInt() ?? 46,
        encode: _readWire(json['encodeWire'] ?? json['encode'],
            _encodesByWire, _encodeAliases, BarcodeEncode.itemBarcode),
        symbology: _readWire(json['symbologyWire'] ?? json['symbology'],
            _symbologiesByWire, const {}, BarcodeSymbology.code128),
        quietZone: (json['quietZone'] as num?)?.toInt() ?? 10,
        x: (json['x'] as num?)?.toInt(),
        y: (json['y'] as num?)?.toInt(),
        showText: json['showText'] != false,
      );

  /// What the field is called on the screen.
  String get label => switch (kind) {
        LabelFieldKind.pharmacy => 'اسم الصيدلية',
        LabelFieldKind.itemName => 'اسم الصنف',
        LabelFieldKind.price => 'السعر',
        LabelFieldKind.barcode => 'الباركود',
        LabelFieldKind.expiry => 'الصلاحية',
        LabelFieldKind.batch => 'التشغيلة',
        LabelFieldKind.code => 'كود الصنف',
        LabelFieldKind.freeText => 'سطر من عندك',
      };
}

/// A whole label as he designed it: the paper, the gap, the order of the lines,
/// the copies, and how hard the printer hits it.
class LabelTemplate {
  const LabelTemplate({
    required this.name,
    this.widthMm = 38,
    this.heightMm = 25,
    this.gapMm = 2.0,
    this.blindFeed = false,
    this.copies = 1,
    this.density = 8,
    this.speed = 4,
    this.rotation = 0,
    this.narrow = 2,
    this.autoFit = true,
    this.perPage = 1,
    this.fields = defaultFields,
    this.design,
  });

  final String name;
  final int widthMm;

  /// The label's height in millimetres. A roll can be 12.5 mm to the label,
  /// so this is not a whole number.
  final double heightMm;

  /// The white space between one sticker and the next, as he measures it with
  /// a ruler. Halves matter: a 12.5 mm sticker on a 25 mm pitch has a 12.5 mm
  /// gap, and half a millimetre of error is half a millimetre of drift a copy.
  final double gapMm;

  /// Feed a fixed length and ask the printer's sensor nothing: the job is the
  /// sticker plus the gap, declared as one length, with GAP 0. It is the
  /// fallback for a printer whose calibration will not agree with the paper.
  final bool blindFeed;
  final int copies;

  /// 0 to 15, the printer's own darkness.
  final int density;

  /// Inches per second, the printer's own speed.
  final int speed;

  /// The quarter turn, in degrees.
  final int rotation;

  /// Narrow bar width in dots. Two is the floor for a scanner at 203 dpi.
  final int narrow;

  final List<LabelField> fields;

  /// The design this label was imported from, when it came from his own label
  /// software. While it is here the label is drawn from it element by element
  /// and the fields above are only a reading of it, so nothing in the app lays
  /// the sticker out on its own.
  final LabelDesign? design;

  /// True means the label lays itself out on the paper: the type sizes, the
  /// bar's height and the white around it all come from the width and height
  /// he picked, so he chooses the roll and nothing else. False keeps every
  /// number exactly as he set it by hand.
  final bool autoFit;

  /// How many stickers one printed page holds, stacked with no gap between
  /// them. His roll is a 38 × 25 mm page carrying two 38 × 12.5 mm labels, and
  /// the printer feeds a whole page per job, so the job must fill the page.
  final int perPage;

  /// What the printer is told to feed for one job.
  double get pageHeightMm => heightMm * (perPage < 1 ? 1 : perPage);

  static const List<LabelField> defaultFields = [
    LabelField(kind: LabelFieldKind.pharmacy, fontSize: 13),
    LabelField(kind: LabelFieldKind.itemName, fontSize: 17),
    LabelField(kind: LabelFieldKind.barcode, height: 46),
    LabelField(kind: LabelFieldKind.price, fontSize: 26),
    LabelField(kind: LabelFieldKind.expiry, fontSize: 11),
  ];

  /// How heavy each kind of line is on the paper, so a label that lays itself
  /// out gives the price more room than the pharmacy's own name.
  static double weightOf(LabelFieldKind kind) => switch (kind) {
        LabelFieldKind.price => 1.5,
        LabelFieldKind.itemName => 1.35,
        LabelFieldKind.pharmacy => 1.0,
        LabelFieldKind.expiry => 0.85,
        LabelFieldKind.batch => 0.85,
        LabelFieldKind.code => 0.85,
        LabelFieldKind.freeText => 0.85,
        LabelFieldKind.barcode => 0,
      };

  /// Dots of white kept round the drawing, on all four sides.
  static int marginFor(int widthMm) {
    final dots = widthMm * 8;
    final margin = (dots * 0.04).round();
    return margin < 3 ? 3 : margin;
  }

  /// The share of the paper the bar gets when the label lays itself out.
  static int barcodeBandFor(int widthMm, double heightMm) {
    final usable = heightMm * 8 - marginFor(widthMm) * 2;
    final band = (usable * 0.34).round();
    if (band < 24) return 24;
    final most = (usable * 0.55).round();
    return band > most ? most : band;
  }

  /// There is no sample name. A sticker that prints a stranger's pharmacy is
  /// worse than a sticker with an empty line: every field on paper comes from
  /// his own data or prints nothing.

  /// The label the app ships with, and the one every fresh install prints on:
  /// his own roll. A 38 × 25 default here is what made the printer advance a
  /// 25 mm page on a 12.5 mm sticker and leave every other label blank.
  static const LabelTemplate shipped = LabelTemplate(
    name: 'ليبل صنف',
    widthMm: 38,
    heightMm: 12.5,
    // Zero: the printer measures the gap on his roll itself. A number here is
    // the fallback he sets by hand.
    gapMm: 0,
    perPage: 1,
    narrow: 4,
    fields: [
      LabelField(kind: LabelFieldKind.pharmacy, fontSize: 22),
      LabelField(kind: LabelFieldKind.itemName, fontSize: 16),
      LabelField(kind: LabelFieldKind.expiry, fontSize: 13),
      LabelField(kind: LabelFieldKind.price, fontSize: 20),
      // His PharmaFly label, measured off the photo: the bars stand about
      // 5 mm tall and the digits are printed under them. 40 dots of bar and
      // 18 dots of white either side is what a 38 mm sticker can hold.
      LabelField(
          kind: LabelFieldKind.barcode,
          height: 40,
          quietZone: 7,
          symbology: BarcodeSymbology.itf,
          showText: true),
    ],
  );

  /// His own roll, from the label software he set up by hand: a 41 × 28 mm
  /// page carrying two 38 × 12.5 mm labels, no gaps.
  static const LabelTemplate ringzRoll = LabelTemplate(
    name: 'رول ركنززن 38 × 12.5',
    widthMm: 38,
    heightMm: 12.5,
    gapMm: 0,
  );

  /// Below this height there is no room for five lines and a bar: the bar, the
  /// price and the item name stay, and the pharmacy's own name, the expiry and
  /// the batch give way.
  static const double shortLabelMm = 18;

  /// A roll short enough that the label has one structure and no choices: the
  /// name across the top, the bar across the middle, the code under it, the
  /// item name under that, and the expiry and the price turned on their sides
  /// at the two edges.
  bool get shortRoll => autoFit && heightMm < shortLabelMm;

  /// The label laid out on the paper he picked: every line's type size and the
  /// bar's height come from the width and height alone, the lines add up to the
  /// paper exactly, and there is no band of nothing under the last line.
  ///
  /// Returns the template unchanged when [autoFit] is off, so a label he tuned
  /// by hand prints exactly as he tuned it.
  LabelTemplate autoFitLayout() {
    if (!autoFit) return this;
    // A short roll: only what he must read at the counter fits.
    final short = heightMm < shortLabelMm;
    bool fits(LabelField field) => switch (field.kind) {
          // A short roll now carries the same structure as the label software
          // he was shown: the pharmacy's name on top, the expiry in a column
          // at the edge. Only the batch and any free line give way.
          LabelFieldKind.batch || LabelFieldKind.freeText => !short,
          _ => true,
        };
    final visible =
        fields.where((field) => field.visible && fits(field)).toList();
    if (visible.isEmpty) return this;

    if (short) {
      // The short sticker has one structure, and its two numbers — the name's
      // size and the bar's height — are his to set on the label screen. They
      // are not recomputed here, or a setting he saved would be overwritten
      // the next time the label is drawn.
      return copyWith(fields: [
        for (final field in fields)
          switch (field.kind) {
            // A field he added and placed himself is never hidden by the
            // short roll: he put it there on purpose.
            LabelFieldKind.batch ||
            LabelFieldKind.freeText =>
              field.placed ? field : field.copyWith(visible: false),
            _ => field,
          },
      ]);
    }

    final margin = marginFor(widthMm);
    final usable = heightMm * 8 - margin * 2;
    final hasBar = visible.any((field) => field.kind == LabelFieldKind.barcode);
    // On a short roll the bar takes the room: a bar a scanner can read is
    // worth more than a bigger item name.
    final band = hasBar
        ? (short ? (usable * 0.5).round() : barcodeBandFor(widthMm, heightMm))
        : 0;
    final textFields =
        visible.where((field) => field.kind != LabelFieldKind.barcode).toList();
    // The renderer leaves one dot between two lines; the type sizes are worked
    // out against what is left after those dots.
    final gaps = textFields.length > 1 ? textFields.length - 1 : 0;
    final textSpace = usable - band - (hasBar ? 2 : 0) - gaps;
    if (textFields.isEmpty || textSpace <= 0) {
      return copyWith(fields: [
        for (final field in fields)
          field.kind == LabelFieldKind.barcode && field.visible
              ? field.copyWith(height: band)
              : field,
      ]);
    }

    final totalWeight =
        textFields.fold<double>(0, (sum, field) => sum + weightOf(field.kind));
    final fitted = <LabelField>[];
    for (final field in fields) {
      if (!field.visible || !fits(field)) {
        fitted.add(field.copyWith(visible: false));
        continue;
      }
      if (field.kind == LabelFieldKind.barcode) {
        fitted.add(field.copyWith(
          height: band,
          // A bar needs white beside it to be read; it is part of the width,
          // not something he has to work out.
          // On a short roll the bar takes the width: six dots of white each
          // side is what the sticker in his hand has, and it is what lets a
          // 13-digit code print at three dots a module instead of two.
          quietZone: short ? 6 : (field.quietZone < 6 ? 6 : field.quietZone),
        ));
        continue;
      }
      final share = textSpace * weightOf(field.kind) / totalWeight;
      // A line box is a shade taller than the type it holds.
      // No ceiling worth the name: on a tall label the type is allowed to be
      // big enough to fill it. Only the floor matters, so a line stays
      // readable.
      final size = (share / 1.15).clamp(8.0, usable.toDouble());
      fitted.add(field.copyWith(fontSize: size));
    }
    return copyWith(fields: fitted);
  }

  LabelTemplate copyWith({
    String? name,
    int? widthMm,
    double? heightMm,
    double? gapMm,
    bool? blindFeed,
    int? copies,
    int? density,
    int? speed,
    int? rotation,
    int? narrow,
    bool? autoFit,
    int? perPage,
    List<LabelField>? fields,
    LabelDesign? design,
    bool clearDesign = false,
  }) =>
      LabelTemplate(
        name: name ?? this.name,
        widthMm: widthMm ?? this.widthMm,
        heightMm: heightMm ?? this.heightMm,
        gapMm: gapMm ?? this.gapMm,
        blindFeed: blindFeed ?? this.blindFeed,
        copies: copies ?? this.copies,
        density: density ?? this.density,
        speed: speed ?? this.speed,
        rotation: rotation ?? this.rotation,
        narrow: narrow ?? this.narrow,
        autoFit: autoFit ?? this.autoFit,
        perPage: perPage ?? this.perPage,
        fields: fields ?? this.fields,
        design: clearDesign ? null : (design ?? this.design),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'widthMm': widthMm,
        'heightMm': heightMm,
        'gapMm': gapMm,
        'blindFeed': blindFeed,
        'copies': copies,
        'density': density,
        'speed': speed,
        'rotation': rotation,
        'narrow': narrow,
        'autoFit': autoFit,
        'perPage': perPage,
        'fields': [for (final field in fields) field.toJson()],
        if (design != null) 'design': design!.toJson(),
      };

  static LabelTemplate fromJson(Map<String, dynamic> json) {
    final width = (json['widthMm'] as num?)?.toInt() ?? 38;
    final height = (json['heightMm'] as num?)?.toDouble() ?? 25;
    final gap = (json['gapMm'] as num?)?.toDouble() ?? 2.0;
    // A template saved before pages existed is the old 38 × 25 single-sticker
    // default, and printing it on his roll feeds 25 mm for a 12.5 mm sticker.
    // It is migrated once, on the way in, so his device cannot keep printing
    // the old geometry after the update.
    final legacy =
        !json.containsKey('perPage') && width == 38 && height == 25 && gap == 2;
    return LabelTemplate(
      name: (json['name'] as String?) ?? 'ليبل صنف',
      widthMm: width,
      heightMm: legacy ? 12.5 : height,
      gapMm: legacy ? 0 : gap,
      blindFeed: json['blindFeed'] == true,
      perPage: (json['perPage'] as num?)?.toInt() ?? (legacy ? 2 : 1),
      copies: (json['copies'] as num?)?.toInt() ?? 1,
      density: (json['density'] as num?)?.toInt() ?? 8,
      speed: (json['speed'] as num?)?.toInt() ?? 4,
      rotation: (json['rotation'] as num?)?.toInt() ?? 0,
      narrow: (json['narrow'] as num?)?.toInt() ?? 2,
      // An imported design is never laid out by the app again: it prints the
      // file's own numbers or nothing.
      autoFit: json['autoFit'] != false,
      fields: [
        for (final field in (json['fields'] as List? ?? const []))
          LabelField.fromJson(field as Map<String, dynamic>)
      ],
      design: json['design'] is Map
          ? LabelDesign.fromJson(
              Map<String, dynamic>.from(json['design'] as Map))
          : null,
    );
  }

  /// The whole set he saved, as one string in the settings table.
  static String encodeAll(List<LabelTemplate> templates) =>
      jsonEncode([for (final t in templates) t.toJson()]);

  static List<LabelTemplate> decodeAll(String raw) {
    try {
      final data = jsonDecode(raw);
      if (data is! List) return const [];
      return [
        for (final entry in data)
          if (entry is Map<String, dynamic>) LabelTemplate.fromJson(entry)
      ];
    } catch (_) {
      return const [];
    }
  }
}

/// What goes in the fields for one item.
class LabelValues {
  const LabelValues({
    required this.pharmacy,
    required this.itemName,
    required this.price,
    this.code = '',
    this.barcode = '',
    this.expiry = '',
    this.batch = '',
  });

  final String pharmacy;
  final String itemName;
  final String price;
  final String code;

  /// The barcode printed on the box, when the item has one.
  final String barcode;
  final String expiry;
  final String batch;

  /// What the bar will actually carry in [room] dots, and what to tell him
  /// when it is not the first choice. The composite bar keeps its expiry only
  /// where the paper has room, falls back to his own item code when the box
  /// barcode is too long, and prints the plain code when no payload fits: a
  /// label he can scan is worth more than a bar that carries nothing.
  BarChoice barChoice(LabelField field, {required int room}) {
    final full = forField(field);
    if (field.kind != LabelFieldKind.barcode || full.isEmpty) {
      return BarChoice(full);
    }
    if (field.encode != BarcodeEncode.composite) return BarChoice(full);

    bool fits(String value) =>
        fitBarcode(value,
            room: room, quiet: field.quietZone, allowEan: false) !=
        null;

    final box = barcode.isEmpty ? code : barcode;
    final candidates = <(String?, String, String)>[
      (
        compositePayload(code: box, price: price, expiry: expiry),
        'box',
        'full'
      ),
      (
        compositePayload(code: box, price: price, withExpiry: false),
        'box',
        'short'
      ),
      (
        compositePayload(code: code, price: price, expiry: expiry),
        'code',
        'full'
      ),
      (
        compositePayload(code: code, price: price, withExpiry: false),
        'code',
        'short'
      ),
    ];
    for (final (value, which, shape) in candidates) {
      if (value == null || !fits(value)) continue;
      final notes = <String>[];
      if (which == 'code' && box != code) {
        notes.add('مش داخل بباركود العلبة، استخدمت كود الصنف');
      }
      if (shape == 'short' && expiry.isNotEmpty) {
        notes.add('الصلاحية مش داخلة في البار على المقاس ده');
      }
      return BarChoice(value,
          allowEan: false, note: notes.isEmpty ? null : notes.join('، '));
    }
    // No payload fits at all: the bar still carries the code, so the label
    // scans and the price is on the paper as words.
    final plain = box;
    if (fitBarcode(plain, room: room, quiet: field.quietZone) != null) {
      return BarChoice(plain,
          note: 'السعر مش داخل في البار على المقاس ده — البار شايل الكود بس');
    }
    return const BarChoice('',
        note: 'مفيش بار بيدخل على المقاس ده — سيب «كود الصنف»');
  }

  /// What the bar carries, without the note.
  String barPayload(LabelField field, {required int room}) =>
      barChoice(field, room: room).value;

  String forField(LabelField field) => switch (field.kind) {
        LabelFieldKind.pharmacy => pharmacy,
        LabelFieldKind.itemName => itemName,
        LabelFieldKind.price => price,
        LabelFieldKind.barcode => switch (field.encode) {
            BarcodeEncode.itemBarcode => barcode.isEmpty ? code : barcode,
            BarcodeEncode.itemCode => code,
            // Everything on the label in one bar: the code, the price and the
            // expiry, in a fixed order the till can read back.
            BarcodeEncode.composite => compositePayload(
                  code: barcode.isEmpty ? code : barcode,
                  price: price,
                  expiry: expiry,
                ) ??
                compositePayload(code: code, price: price, expiry: expiry) ??
                '',
            // The bar carries the number; the currency is Arabic and no bar
            // can hold it.
            BarcodeEncode.price => price.replaceAll(RegExp(r"[^0-9.]"), ""),
            BarcodeEncode.name => itemName,
            BarcodeEncode.custom => field.text,
          },
        LabelFieldKind.expiry => expiry.isEmpty ? '' : 'صلاحية $expiry',
        LabelFieldKind.batch => batch.isEmpty ? '' : 'تشغيلة $batch',
        LabelFieldKind.code => code,
        LabelFieldKind.freeText => field.text,
      };
}

/// What a bar carries, and what to say when it is not the first choice.
class BarChoice {
  const BarChoice(this.value, {this.allowEan = true, this.note});

  final String value;

  /// A payload is digits that only look like a code: it is never drawn as an
  /// EAN, so it can never be mistaken for the box's own code.
  final bool allowEan;

  /// The quiet line under the payload when the bar had to give something up.
  final String? note;
}


/// Where an exported label design goes: Android's share sheet by default, or a
/// folder he picks. Written by wire name, so an obfuscated build reads back
/// what the previous one wrote.
const String kLabelExportKey = 'export.label';
const String kLabelExportShare = 'share';
const String kLabelExportFolder = 'folder';
