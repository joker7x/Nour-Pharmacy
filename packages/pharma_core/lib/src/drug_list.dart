/// Merging an outside drug list into the shop's own shelf.
///
/// The rule the whole file is built around: the shop's data is the truth. A
/// merge fills fields that are empty and touches nothing else - no item is
/// added, none is deleted, no price, no stock, no barcode he already has. What
/// he typed by hand outranks anything a file says.
library;

import 'models/item.dart';

/// One row of a drug list file, as it is read off the CSV.
class DrugRow {
  const DrugRow({
    required this.line,
    required this.englishName,
    required this.arabicName,
    required this.previousPrice,
    required this.price,
    required this.activeSubstance,
    required this.category,
    required this.company,
    required this.form,
    required this.barcode,
  });

  /// Which line of the file this came from, so a report can point at it.
  final int line;
  final String englishName;
  final String arabicName;
  final String previousPrice;
  final String price;
  final String activeSubstance;
  final String category;
  final String company;
  final String form;
  final String barcode;
}

/// What one item gained, and from which row.
class MergeFill {
  const MergeFill({required this.itemId, required this.rowLine, required this.fields});
  final int itemId;
  final int rowLine;

  /// Field name to the value it was given.
  final Map<String, String> fields;
}

/// The whole plan, before a single row is written.
class MergePlan {
  const MergePlan({
    required this.fills,
    required this.rowsRead,
    required this.matchedByBarcode,
    required this.matchedByName,
    required this.ambiguous,
    required this.unmatchedItems,
  });

  final List<MergeFill> fills;
  final int rowsRead;
  final int matchedByBarcode;
  final int matchedByName;

  /// Items the file could point at more than one way: never filled on a guess.
  final int ambiguous;
  final int unmatchedItems;

  int get itemsTouched => fills.length;
  int get fieldsFilled => fills.fold(0, (n, f) => n + f.fields.length);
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

/// Reads the drug list file. RFC 4180 quoting, because the description column
/// carries commas and line breaks: a naive split would shift every column after
/// it.
List<DrugRow> parseDrugList(String text) {
  final rows = <List<String>>[];
  var field = StringBuffer();
  var row = <String>[];
  var quoted = false;

  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (quoted) {
      if (c == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        field.write(c);
      }
      continue;
    }
    if (c == '"') {
      quoted = true;
    } else if (c == ',') {
      row.add(field.toString());
      field = StringBuffer();
    } else if (c == '\n') {
      row.add(field.toString());
      rows.add(row);
      row = <String>[];
      field = StringBuffer();
    } else if (c != '\r') {
      field.write(c);
    }
  }
  if (field.isNotEmpty || row.isNotEmpty) {
    row.add(field.toString());
    rows.add(row);
  }

  final out = <DrugRow>[];
  for (var i = 0; i < rows.length; i++) {
    final r = rows[i];
    if (r.length < 12) continue;
    final english = r[1].trim();
    final arabic = r[2].trim();
    if (english.isEmpty && arabic.isEmpty) continue;
    out.add(DrugRow(
      line: i + 1,
      englishName: english,
      arabicName: arabic,
      previousPrice: r[3].trim(),
      price: r[4].trim(),
      activeSubstance: r[5].trim(),
      category: r[7].trim(),
      company: r[8].trim(),
      form: r[9].trim(),
      barcode: r[11].trim(),
    ));
  }
  return out;
}

String _fold(String text) {
  var s = text.toUpperCase();
  s = s
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي');
  s = s.replaceAll(RegExp(r'[^A-Z0-9%\u0621-\u064A]+'), ' ');
  return s.trim().replaceAll(RegExp(r'\s+'), ' ');
}

const _strengthUnits = {'MG', 'GM', 'G', 'ML', 'MCG', 'IU', '%'};
const _countUnits = {
  'TAB', 'TABS', 'T', 'FCTAB', 'CAP', 'CAPS', 'AMP', 'AMPS', 'VIAL', 'VIALS',
  'SUPP', 'SACHET', 'PCS', 'PC', 'SYR', 'SYP', 'SPRAY', 'DROP', 'DROPS',
  'CREAM', 'GEL', 'OINT', 'LOTION',
};

/// The name without its dose and pack, and the two numbers that tell two
/// strengths of one medicine apart.
(String, String, String) _shape(String name) {
  final tokens = _fold(name).split(' ');
  final base = <String>[];
  var strength = '';
  var count = '';
  for (final token in tokens) {
    if (token.isEmpty) continue;
    final m = RegExp(r'^(\d+(?:\.\d+)?)([A-Z%]*)$').firstMatch(token);
    if (m != null) {
      final number = double.tryParse(m.group(1)!) ?? 0;
      final unit = m.group(2) ?? '';
      final shown = number == number.roundToDouble()
          ? number.round().toString()
          : number.toString();
      if (_strengthUnits.contains(unit)) {
        strength = strength.isEmpty ? shown : strength;
      } else if (unit.isEmpty || _countUnits.contains(unit)) {
        count = count.isEmpty ? shown : count;
      }
      continue;
    }
    if (_strengthUnits.contains(token) || _countUnits.contains(token)) continue;
    base.add(token);
  }
  return (base.join(' '), strength, count);
}

/// Plans a merge. Pure: it reads the shelf and the file and returns what it
/// would write, so the screen can show the numbers before anything lands.
MergePlan planDrugListMerge(List<Item> items, List<DrugRow> rows) {
  final byBarcode = <String, List<DrugRow>>{};
  final byName = <String, List<DrugRow>>{};
  for (final row in rows) {
    for (final code in {row.barcode, row.barcode}) {
      if (code.isNotEmpty) {
        (byBarcode[code] ??= []).add(row);
      }
    }
    for (final name in [row.englishName, row.arabicName]) {
      final key = _shape(name).$1;
      if (key.isNotEmpty) (byName[key] ??= []).add(row);
    }
  }

  final fills = <MergeFill>[];
  var byCode = 0;
  var byNaming = 0;
  var ambiguous = 0;
  var unmatched = 0;

  for (final item in items) {
    DrugRow? row;
    final codes = <String>{...item.barcodes, if (item.barcode != null) item.barcode!};
    for (final code in codes) {
      final hit = byBarcode[code];
      if (hit != null && hit.isNotEmpty) {
        row = hit.first;
        byCode++;
        break;
      }
    }
    if (row == null) {
      final (base, strength, count) = _shape(item.name);
      final candidates = <DrugRow>[
        ...?byName[base],
        if (item.nameAr != null) ...?byName[_shape(item.nameAr!).$1],
      ];
      final scored = <(int, DrugRow)>[];
      for (final candidate in candidates) {
        final (_, cStrength, cCount) = _shape(candidate.englishName);
        final (_, aStrength, aCount) = _shape(candidate.arabicName);
        final strength2 = cStrength.isEmpty ? aStrength : cStrength;
        final count2 = cCount.isEmpty ? aCount : cCount;
        var score = 0;
        if (strength.isNotEmpty && strength2.isNotEmpty) {
          score += strength == strength2 ? 3 : -4;
        }
        if (count.isNotEmpty && count2.isNotEmpty) {
          score += count == count2 ? 1 : -1;
        }
        scored.add((score, candidate));
      }
      scored.sort((a, b) => b.$1.compareTo(a.$1));
      if (scored.isNotEmpty && scored.first.$1 >= 3) {
        row = scored.first.$2;
        byNaming++;
      } else if (scored.isNotEmpty && scored.first.$1 >= 1) {
        // The name agrees but the pack does not: a guess that could write the
        // wrong medicine into his shelf. Left for him to decide.
        ambiguous++;
      } else {
        unmatched++;
      }
    }
    if (row == null) continue;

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
    // A barcode is only given when he has none and no other item already owns
    // it: two items behind one barcode is a scanning mistake waiting to happen.
    if (item.barcode == null || item.barcode!.trim().isEmpty) {
      final code = row.barcode;
      if (code.isNotEmpty && !byBarcode.containsKey(code)) {
        fields['barcode'] = code;
      }
    }
    if (fields.isNotEmpty) {
      fills.add(MergeFill(itemId: item.id, rowLine: row.line, fields: fields));
    }
  }

  return MergePlan(
    fills: fills,
    rowsRead: rows.length,
    matchedByBarcode: byCode,
    matchedByName: byNaming,
    ambiguous: ambiguous,
    unmatchedItems: unmatched,
  );
}

/// The item with the planned fields written in. Everything the plan does not
/// name is carried over untouched - which is the whole promise of the merge.
Item applyMergeFill(Item item, MergeFill fill) {
  String pick(String key, String? current) =>
      fill.fields[key] ?? current ?? '';
  String? pickOrNull(String key, String? current) {
    final value = pick(key, current).trim();
    return value.isEmpty ? current : value;
  }

  final barcodes = fill.fields.containsKey('barcode')
      ? <String>{...item.barcodes, fill.fields['barcode']!}.toList()
      : item.barcodes;

  return item.copyWith(
    nameAr: pickOrNull('nameAr', item.nameAr),
    englishName: pickOrNull('englishName', item.englishName),
    activeSubstance: pickOrNull('activeSubstance', item.activeSubstance),
    company: pickOrNull('company', item.company),
    form: pickOrNull('form', item.form),
    category: pick('category', item.category),
    barcodes: barcodes,
    updatedAt: DateTime.now().toIso8601String(),
    rev: item.rev + 1,
  );
}
