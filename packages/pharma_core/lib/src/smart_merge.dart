/// A smarter pass over a drug list: matches on the name as well as the barcode,
/// but never merges two different packs.
///
/// The rule that keeps it honest: the name may be fuzzy, the medicine may not.
/// A row is only taken when the name agrees *and* the strength agrees *and* the
/// pack count agrees - or when one of those is simply absent from one side.
/// Present and different is always a refusal, never a guess.
library;

import 'models/item.dart';
import 'money.dart';
import 'drug_list.dart';

/// Why a row that looked like an item was still left alone.
enum RefusalReason {
  strength,
  pack,
  code,

  /// One side names a strength or a pack count and the other says nothing.
  /// Under the strict rule that silence is a doubt, not a match.
  missing,

  /// The two names carry two different forms: a syrup is not a tablet.
  form,

  /// His barcode points at more than one row of the file, and they disagree.
  barcode,
}

/// What the smart pass would do, before a single row is written.
class SmartMergePlan {
  const SmartMergePlan({
    required this.fills,
    required this.barcodes,
    required this.prices,
    required this.refused,
    required this.rowsRead,
    required this.matchedByBarcode,
    required this.matchedByName,
    required this.unmatchedItems,
  });

  /// Fields that are empty on the shelf and known by the file.
  final List<MergeFill> fills;

  /// Barcodes the file knows and the item does not: added for search only,
  /// never replacing his own.
  final List<SmartBarcodeAdd> barcodes;

  /// Prices that differ. Nothing here is applied by itself: it is what the
  /// screen shows him before he decides.
  final List<SmartPriceDiff> prices;

  /// Rows refused because the medicine or the pack did not agree.
  final List<SmartRefusal> refused;

  final int rowsRead;
  final int matchedByBarcode;
  final int matchedByName;
  final int unmatchedItems;

  int get itemsTouched => fills.length;
  int get fieldsFilled => fills.fold(0, (n, f) => n + f.fields.length);
  int get refusedStrength =>
      refused.where((r) => r.reason == RefusalReason.strength).length;
  int get refusedPack =>
      refused.where((r) => r.reason == RefusalReason.pack).length;
  int get refusedCode =>
      refused.where((r) => r.reason == RefusalReason.code).length;
  int get refusedMissing =>
      refused.where((r) => r.reason == RefusalReason.missing).length;
  int get refusedForm =>
      refused.where((r) => r.reason == RefusalReason.form).length;
  int get refusedBarcode =>
      refused.where((r) => r.reason == RefusalReason.barcode).length;
  int get priceHigher => prices.where((p) => p.file.piasters > p.his.piasters).length;
  int get priceLower => prices.where((p) => p.file.piasters < p.his.piasters).length;
  int get priceEmpty => prices.where((p) => p.his.piasters == 0).length;

  Map<String, int> get byField {
    final out = <String, int>{};
    for (final fill in fills) {
      for (final key in fill.fields.keys) {
        out[key] = (out[key] ?? 0) + 1;
      }
    }
    return out;
  }
}

class SmartBarcodeAdd {
  const SmartBarcodeAdd({required this.itemId, required this.code, required this.rowLine});
  final int itemId;
  final String code;
  final int rowLine;
}

class SmartPriceDiff {
  const SmartPriceDiff({required this.itemId, required this.his, required this.file});
  final int itemId;
  final Money his;
  final Money file;
}

class SmartRefusal {
  const SmartRefusal({
    required this.itemId,
    required this.reason,
    required this.rowLine,
    required this.rowName,
    required this.hisStrength,
    required this.rowStrength,
    required this.hisPack,
    required this.rowPack,
  });
  final int itemId;
  final RefusalReason reason;
  final int rowLine;
  final String rowName;
  final String hisStrength;
  final String rowStrength;
  final String hisPack;
  final String rowPack;
}

/// The three parts a drug name is read as: what it is, how strong it is, how
/// many are in the box.
class NameParts {
  const NameParts(this.base, this.strength, this.pack, this.codes);
  final String base;
  final String strength;
  final String pack;

  /// Numbers in the name that are neither the strength nor the pack count:
  /// «G01», «فورت», «بلس 2». Two names with different ones are different
  /// products, however alike the rest looks.
  final List<String> codes;

  bool get hasStrength => strength.isNotEmpty;
  bool get hasPack => pack.isNotEmpty;
  bool get hasCodes => codes.isNotEmpty;
}

const _strengthUnits = [
  'mcg', 'mg', 'gm', 'g', 'ml', 'iu', 'i.u', '%',
  'ميكروجرام', 'مجم', 'ملجم', 'جم', 'جرام', 'مل', 'وحده', 'وحدة',
];

const _packWords = [
  'tablets', 'tablet', 'tabs', 'tab', 'capsules', 'capsule', 'caps', 'cap',
  'sachets', 'sachet', 'supp', 'amps', 'amp', 'vials', 'vial', 'pcs', 'pc',
  'اقراص', 'قرص', 'كبسولات', 'كبسوله', 'كبسولة', 'امبولات', 'امبول',
  'اكياس', 'كيس', 'لبوس', 'فيال', 'قطاره', 'قطارة', 'بخاخ', 'انبوبه',
];

/// Arabic and Latin spelled the same way: alef and ya and ta-marbuta folded,
/// diacritics and tatweel gone, punctuation turned into a space.
String foldName(String input) {
  final lower = input.toLowerCase();
  final out = StringBuffer();
  for (final rune in lower.runes) {
    final c = String.fromCharCode(rune);
    if (rune >= 0x064B && rune <= 0x0652) continue; // tashkeel
    if (rune == 0x0640) continue; // tatweel
    switch (c) {
      case 'أ' || 'إ' || 'آ' || 'ٱ':
        out.write('ا');
      case 'ى' || 'ي':
        out.write('ي');
      case 'ة':
        out.write('ه');
      case 'ؤ':
        out.write('و');
      case 'ئ':
        out.write('ي');
      default:
        final isWord = RegExp(r'[0-9a-z\u0600-\u06ff]').hasMatch(c);
        out.write(isWord ? c : ' ');
    }
  }
  return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Splits a name into base, strength and pack count.
NameParts readName(String? raw) {
  final text = foldName(raw ?? '');
  if (text.isEmpty) return const NameParts('', '', '', []);

  var strength = '';
  final unitPattern = _strengthUnits.join('|');
  final strengthMatch =
      RegExp('(\\d+(?:[.,]\\d+)?)\\s*($unitPattern)(?![a-z\\u0600-\\u06ff])')
          .firstMatch(text);
  if (strengthMatch != null) {
    final amount = strengthMatch.group(1)!.replaceAll(',', '.');
    strength = '$amount${strengthMatch.group(2)!}';
  }

  var pack = '';
  final packPattern = _packWords.join('|');
  final packMatch = RegExp('(\\d+)\\s*($packPattern)').firstMatch(text);
  if (packMatch != null) {
    pack = packMatch.group(1)!;
  } else {
    // «اوجمنتين 1 جم 10» - a bare number at the end is the count.
    final tail = RegExp(r'\s(\d{1,3})$').firstMatch(text);
    if (tail != null && strengthMatch == null) pack = tail.group(1)!;
  }

  var withoutTokens = text;
  if (strengthMatch != null) {
    withoutTokens = withoutTokens.replaceFirst(strengthMatch.group(0)!, ' ');
  }
  if (packMatch != null) {
    withoutTokens = withoutTokens.replaceFirst(packMatch.group(0)!, ' ');
  }
  // What is left of the numbers is a model or a variant, not a dose.
  final codes = RegExp(r'\d+(?:[.,]\d+)?')
      .allMatches(withoutTokens)
      .map((m) => m.group(0)!.replaceAll(',', '.'))
      .toList()
    ..sort();
  var base = withoutTokens.replaceAll(RegExp(r'\d+(?:[.,]\d+)?'), ' ');
  // The form word («tab», «قرص») is its own field on the item, so it is not
  // part of what makes two names the same thing.
  final formWords = {..._packWords, ..._strengthUnits};
  base = base
      .split(' ')
      .where((word) => word.isNotEmpty && !formWords.contains(word))
      .join(' ');
  return NameParts(base, strength, pack, codes);
}

/// Plans the smart pass. Pure: it reads the shelf and the file and returns what
/// it would write.
/// How much doubt the pass tolerates.
///
/// [loose] takes a name match when one side simply does not name a strength or
/// a pack. [strict] treats that silence as a doubt and leaves the item for him
/// to look at: the point of the strict pass is that no wrong box is ever
/// written, even at the cost of filling fewer.
enum MergeStrictness { loose, strict }

SmartMergePlan planSmartMerge(
  List<Item> items,
  List<DrugRow> rows, {
  MergeStrictness strictness = MergeStrictness.loose,
}) {
  final strict = strictness == MergeStrictness.strict;
  final byCode = <String, List<DrugRow>>{};
  final byBase = <String, List<DrugRow>>{};
  for (final row in rows) {
    if (row.barcode.isNotEmpty) (byCode[row.barcode] ??= []).add(row);
    for (final name in [row.englishName, row.arabicName]) {
      final base = readName(name).base;
      if (base.isNotEmpty) (byBase[base] ??= []).add(row);
    }
  }

  final fills = <MergeFill>[];
  final barcodes = <SmartBarcodeAdd>[];
  final prices = <SmartPriceDiff>[];
  final refused = <SmartRefusal>[];
  var byBarcode = 0;
  var byName = 0;
  var unmatched = 0;

  // A barcode that the file gives to more than one row may not be handed out.
  final sharedCodes = {
    for (final entry in byCode.entries)
      if (entry.value.length > 1) entry.key
  };

  for (final item in items) {
    DrugRow? row;
    SmartRefusal? codeRefusal;
    for (final code in item.barcodes) {
      final hit = byCode[code];
      if (hit != null && hit.isNotEmpty) {
        if (strict && hit.length > 1 && !_rowsAgree(hit)) {
          // His barcode sits on several rows of the file that say different
          // things. Picking one would be a coin toss.
          codeRefusal = SmartRefusal(
            itemId: item.id,
            reason: RefusalReason.barcode,
            rowLine: hit.first.line,
            rowName: hit.first.englishName,
            hisStrength: readName(item.name).strength,
            rowStrength: readName(hit.first.englishName).strength,
            hisPack: readName(item.name).pack,
            rowPack: readName(hit.first.englishName).pack,
          );
          break;
        }
        row = hit.first;
        byBarcode++;
        break;
      }
    }
    if (codeRefusal != null) {
      refused.add(codeRefusal);
      continue;
    }

    if (row == null) {
      final mine = readName(item.name);
      final candidates = <DrugRow>[
        ...?byBase[mine.base],
        if (item.nameAr != null) ...?byBase[readName(item.nameAr).base],
      ];
      DrugRow? accepted;
      SmartRefusal? refusal;
      for (final candidate in candidates) {
        for (final other in [candidate.englishName, candidate.arabicName]) {
          final theirs = readName(other);
          if (theirs.base.isEmpty || theirs.base != mine.base) continue;
          if (mine.hasCodes && theirs.hasCodes && mine.codes.join(',') != theirs.codes.join(',')) {
            refusal ??= SmartRefusal(
              itemId: item.id,
              reason: RefusalReason.code,
              rowLine: candidate.line,
              rowName: candidate.englishName,
              hisStrength: mine.strength,
              rowStrength: theirs.strength,
              hisPack: mine.pack,
              rowPack: theirs.pack,
            );
            continue;
          }
          if (strict && mine.hasStrength != theirs.hasStrength) {
            refusal ??= SmartRefusal(
              itemId: item.id,
              reason: RefusalReason.missing,
              rowLine: candidate.line,
              rowName: candidate.englishName,
              hisStrength: mine.strength,
              rowStrength: theirs.strength,
              hisPack: mine.pack,
              rowPack: theirs.pack,
            );
            continue;
          }
          if (strict && mine.hasPack != theirs.hasPack) {
            refusal ??= SmartRefusal(
              itemId: item.id,
              reason: RefusalReason.missing,
              rowLine: candidate.line,
              rowName: candidate.englishName,
              hisStrength: mine.strength,
              rowStrength: theirs.strength,
              hisPack: mine.pack,
              rowPack: theirs.pack,
            );
            continue;
          }
          if (strict) {
            final myForm = foldForm(item.form);
            final theirForm = foldForm(candidate.form);
            if (myForm.isNotEmpty &&
                theirForm.isNotEmpty &&
                myForm != theirForm) {
              refusal ??= SmartRefusal(
                itemId: item.id,
                reason: RefusalReason.form,
                rowLine: candidate.line,
                rowName: candidate.englishName,
                hisStrength: mine.strength,
                rowStrength: theirs.strength,
                hisPack: mine.pack,
                rowPack: theirs.pack,
              );
              continue;
            }
          }
          final strengthClash = mine.hasStrength &&
              theirs.hasStrength &&
              mine.strength != theirs.strength;
          if (strengthClash) {
            refusal ??= SmartRefusal(
              itemId: item.id,
              reason: RefusalReason.strength,
              rowLine: candidate.line,
              rowName: candidate.englishName,
              hisStrength: mine.strength,
              rowStrength: theirs.strength,
              hisPack: mine.pack,
              rowPack: theirs.pack,
            );
            continue;
          }
          final packClash =
              mine.hasPack && theirs.hasPack && mine.pack != theirs.pack;
          if (packClash) {
            refusal ??= SmartRefusal(
              itemId: item.id,
              reason: RefusalReason.pack,
              rowLine: candidate.line,
              rowName: candidate.englishName,
              hisStrength: mine.strength,
              rowStrength: theirs.strength,
              hisPack: mine.pack,
              rowPack: theirs.pack,
            );
            continue;
          }
          accepted = candidate;
          break;
        }
        if (accepted != null) break;
      }
      if (accepted != null) {
        row = accepted;
        byName++;
      } else if (refusal != null) {
        refused.add(refusal);
        continue;
      } else {
        unmatched++;
        continue;
      }
    }

    final fields = <String, String>{};
    void take(String field, String? current, String? incoming) {
      final have = (current ?? '').trim();
      final add = (incoming ?? '').trim();
      if (have.isEmpty && add.isNotEmpty) fields[field] = add;
    }

    take('nameAr', item.nameAr, row.arabicName);
    take('englishName', item.englishName, row.englishName);
    take('activeSubstance', item.activeSubstance, row.activeSubstance);
    take('company', item.company, row.company);
    take('form', item.form, row.form);
    take('category', item.category, row.category);
    if (fields.isNotEmpty) {
      fills.add(MergeFill(itemId: item.id, rowLine: row.line, fields: fields));
    }

    // His own barcode stays first and stays his. The file's is only added when
    // he has none of it and no other item is behind it.
    final code = row.barcode;
    if (code.isNotEmpty &&
        !sharedCodes.contains(code) &&
        !item.barcodes.contains(code)) {
      barcodes.add(SmartBarcodeAdd(itemId: item.id, code: code, rowLine: row.line));
    }

    final filePrice = _priceOf(row.price);
    if (filePrice != null && item.salesPrice != filePrice) {
      prices.add(SmartPriceDiff(
          itemId: item.id, his: item.salesPrice, file: filePrice));
    }
  }

  return SmartMergePlan(
    fills: fills,
    barcodes: barcodes,
    prices: prices,
    refused: refused,
    rowsRead: rows.length,
    matchedByBarcode: byBarcode,
    matchedByName: byName,
    unmatchedItems: unmatched,
  );
}

/// The form, folded to one word per kind of thing: a syrup is never a tablet.
String foldForm(String? raw) {
  final text = foldName(raw ?? '');
  if (text.isEmpty) return '';
  for (final entry in _formWords.entries) {
    if (entry.value.contains(text)) return entry.key;
  }
  return text;
}

const _formWords = {
  'tablet': {'tab', 'tabs', 'tablet', 'tablets', 'fctab', 'f c tab', 'قرص', 'اقراص', 'أقراص'},
  'capsule': {'cap', 'caps', 'capsule', 'capsules', 'كبسوله', 'كبسولات', 'كبسولة'},
  'syrup': {'syrup', 'syp', 'syr', 'شراب'},
  'suspension': {'susp', 'suspension', 'معلق'},
  'drop': {'drop', 'drops', 'قطره', 'قطارة', 'نقط'},
  'cream': {'cream', 'كريم'},
  'ointment': {'oint', 'ointment', 'مرهم'},
  'gel': {'gel', 'جل'},
  'suppository': {'supp', 'suppository', 'لبوس'},
  'ampoule': {'amp', 'amps', 'ampoule', 'امبول', 'امبولات'},
  'sachet': {'sachet', 'sachets', 'كيس', 'اكياس'},
  'spray': {'spray', 'بخاخ'},
  'injection': {'vial', 'vials', 'inj', 'فيال', 'حقن'},
  'solution': {'solution', 'sol', 'محلول'},
};

/// Whether every row the file gives one barcode says the same thing.
bool _rowsAgree(List<DrugRow> rows) {
  final first = rows.first;
  for (final row in rows.skip(1)) {
    if (row.englishName != first.englishName) return false;
    if (row.arabicName != first.arabicName) return false;
    if (row.activeSubstance != first.activeSubstance) return false;
    if (row.company != first.company) return false;
    if (row.form != first.form) return false;
  }
  return true;
}

Money? _priceOf(String raw) {
  final text = raw.trim().replaceAll(',', '');
  if (text.isEmpty) return null;
  final value = double.tryParse(text);
  if (value == null || value <= 0) return null;
  return Money((value * 100).round());
}


/// The words a review mark is stored with.
///
/// Wire names, not enum names: an obfuscated build renames identifiers, and a
/// mark written as `RefusalReason.missing` would read back as nothing at all.
/// These strings are a protocol with his own shelf.
const String reviewPrefix = 'review.';

String reviewWire(RefusalReason reason) => switch (reason) {
      RefusalReason.strength => 'review.strength',
      RefusalReason.pack => 'review.pack',
      RefusalReason.code => 'review.code',
      RefusalReason.missing => 'review.missing',
      RefusalReason.form => 'review.form',
      RefusalReason.barcode => 'review.barcode',
    };

/// What the shelf says out loud for each mark.
String reviewLabelAr(String wire) => switch (wire) {
      'review.strength' => 'التركيز مختلف',
      'review.pack' => 'عدد العلبة مختلف',
      'review.code' => 'رقم في الاسم مختلف',
      'review.missing' => 'طرف ناقص تركيز أو علبة',
      'review.form' => 'الشكل مختلف',
      'review.barcode' => 'باركود متعارض في الملف',
      _ => 'محتاج مراجعة',
    };

bool isReviewMark(String? state) =>
    state != null && state.startsWith(reviewPrefix);

/// One space between words, nothing at the ends. Every field that comes from
/// the file goes through this before it is written.
String tidyText(String raw) =>
    raw.replaceAll(RegExp(r'[\t\n\r]+'), ' ').replaceAll(RegExp(r' {2,}'), ' ').trim();

/// English names are written the way his own shelf writes them: capitals.
String tidyEnglish(String raw) => tidyText(raw).toUpperCase();

/// What the shelf becomes. Pure, and it only ever moves a field from empty to
/// known, a price up, or a mark on. Stock, cost, code and pack size are never
/// touched by anything in this file.
class SmartMergeOutcome {
  const SmartMergeOutcome({
    required this.changed,
    required this.filledItems,
    required this.barcodesAdded,
    required this.pricesRaised,
    required this.reviewMarked,
  });
  final List<Item> changed;
  final int filledItems;
  final int barcodesAdded;
  final int pricesRaised;
  final int reviewMarked;
}

SmartMergeOutcome applySmartMerge(List<Item> items, SmartMergePlan plan) {
  final fills = {for (final f in plan.fills) f.itemId: f};
  final codes = <int, List<String>>{};
  for (final b in plan.barcodes) {
    (codes[b.itemId] ??= []).add(b.code);
  }
  final raises = <int, Money>{};
  for (final p in plan.prices) {
    if (p.file.piasters > p.his.piasters) raises[p.itemId] = p.file;
  }
  final marks = <int, RefusalReason>{};
  for (final r in plan.refused) {
    marks[r.itemId] = r.reason;
  }

  final changed = <Item>[];
  var filledItems = 0;
  var barcodesAdded = 0;
  var pricesRaised = 0;
  var reviewMarked = 0;

  for (final item in items) {
    var next = item;
    var touched = false;

    final fill = fills[item.id];
    if (fill != null) {
      filledItems++;
      touched = true;
      for (final entry in fill.fields.entries) {
        final value = entry.value;
        switch (entry.key) {
          case 'englishName':
            next = next.copyWith(englishName: tidyEnglish(value));
          case 'nameAr':
            next = next.copyWith(nameAr: tidyText(value));
          case 'activeSubstance':
            next = next.copyWith(activeSubstance: tidyText(value));
          case 'company':
            next = next.copyWith(company: tidyText(value));
          case 'form':
            next = next.copyWith(form: tidyText(value));
          case 'category':
            next = next.copyWith(category: tidyText(value));
        }
      }
    }

    final add = codes[item.id];
    if (add != null && add.isNotEmpty) {
      barcodesAdded += add.length;
      touched = true;
      next = next.copyWith(barcodes: [...next.barcodes, ...add]);
    }

    final raise = raises[item.id];
    if (raise != null) {
      pricesRaised++;
      touched = true;
      next = next.copyWith(salesPrice: raise);
    }

    final mark = marks[item.id];
    if (mark != null) {
      reviewMarked++;
      final wire = reviewWire(mark);
      // Already marked with the same reason: nothing to write. A second run of
      // the same file must not touch a single row.
      if (next.matchState != wire) {
        touched = true;
        next = next.copyWith(matchState: wire);
      }
    }

    if (touched) changed.add(next);
  }

  return SmartMergeOutcome(
    changed: changed,
    filledItems: filledItems,
    barcodesAdded: barcodesAdded,
    pricesRaised: pricesRaised,
    reviewMarked: reviewMarked,
  );
}
