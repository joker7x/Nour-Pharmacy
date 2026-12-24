import 'label_template.dart' show BarcodeSymbology;

/// A bar that fits its paper: which symbology to draw, how wide one module is
/// in dots, and how wide the whole bar comes out.
class BarcodeFit {
  const BarcodeFit({
    required this.value,
    required this.symbology,
    required this.modules,
    required this.module,
  });

  final String value;
  final BarcodeSymbology symbology;

  /// How many modules wide the bar is at this symbology.
  final int modules;

  /// Dots per module.
  final int module;

  int get dots => modules * module;
}

/// Whether [value] is a 13-digit code with a correct EAN-13 check digit. His
/// boxes carry those, so this is the normal case on a pharmacy shelf.
bool isEan13(String value) {
  if (value.length != 13) return false;
  if (value.codeUnits.any((c) => c < 48 || c > 57)) return false;
  var sum = 0;
  for (var i = 0; i < 12; i++) {
    final digit = value.codeUnitAt(i) - 48;
    sum += i.isEven ? digit : digit * 3;
  }
  final check = (10 - sum % 10) % 10;
  return check == value.codeUnitAt(12) - 48;
}

/// How wide a value is in modules at a symbology. EAN-13 is a fixed 95 and
/// Code 39 is about thirteen modules a character; Code 128 depends on how the
/// encoder pairs digits into code set C, so it is worked out properly here: a
/// start, the data, a check and a stop of thirteen. Guessing this by hand is
/// how a bar ends up wider than the paper.
int modulesFor(String value, BarcodeSymbology symbology) {
  switch (symbology) {
    case BarcodeSymbology.ean13:
      return 95;
    case BarcodeSymbology.code39:
      return (value.length + 2) * 13;
    case BarcodeSymbology.itf:
      // Interleaved 2 of 5: a start of four modules, nine modules a digit
      // (two digits share five bars and five spaces), and a stop of five.
      return 4 + 9 * _itfDigits(value).length + 5;
    case BarcodeSymbology.code128:
      return 11 * code128Symbols(value) + 13;
  }
}

/// Interleaved 2 of 5 carries digits in pairs, so an odd count gets a leading
/// zero — the way every label program does it — and anything that is not
/// digits at all cannot be printed in it.
String _itfDigits(String value) {
  final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
  return digits.length.isOdd ? '0$digits' : digits;
}

/// The symbols a Code 128 needs for [value], choosing code set C wherever two
/// digits pair up and set B for everything else. Start, check and stop are
/// counted: a bar that is one symbol short is a bar that runs off the label.
int code128Symbols(String value) {
  final n = value.length;
  if (n == 0) return 2;
  bool digit(int i) {
    final c = value.codeUnitAt(i);
    return c >= 48 && c <= 57;
  }

  const b = 0, c = 1;
  // best[i][set]: symbols from i to the end, already inside that set.
  final best = List.generate(n + 1, (_) => [1 << 30, 1 << 30]);
  best[n][b] = 0;
  best[n][c] = 0;
  for (var i = n - 1; i >= 0; i--) {
    // In set B: one character, or switch to C for a digit pair.
    var run = 1 + best[i + 1][b];
    if (i + 1 < n && digit(i) && digit(i + 1)) {
      final swap = 1 + 1 + best[i + 2][c];
      if (swap < run) run = swap;
    }
    best[i][b] = run;
    // In set C: a digit pair, or switch to B for one character.
    if (i + 1 < n && digit(i) && digit(i + 1)) {
      var pair = 1 + best[i + 2][c];
      final swap = 1 + 1 + best[i + 1][b];
      if (swap < pair) pair = swap;
      best[i][c] = pair;
    } else {
      best[i][c] = 1 + 1 + best[i + 1][b];
    }
  }
  final data = best[0][b] < best[0][c] ? best[0][b] : best[0][c];
  // Start, the data, the check and the stop.
  return 1 + data + 2;
}

/// The symbology a value should be printed with, whatever the template asked
/// for: a real EAN-13 goes out as EAN-13, because 95 modules fit where a
/// Code 128 of the same digits does not, and everything else stays Code 128.
BarcodeSymbology symbologyFor(String value, BarcodeSymbology asked) {
  // A real EAN-13 is an EAN-13 whatever the template asks for: squeezing
  // thirteen digits into Interleaved 2 of 5 puts the bars at a dot a module,
  // which most scanners will not read, and he would blame the app.
  if (isEan13(value)) return BarcodeSymbology.ean13;
  // Thirteen digits that fail the check digit are still the item's number:
  // Code 128 carries them exactly, where Interleaved 2 of 5 would have to
  // invent a leading zero and print a number that is not the item's.
  if (value.length == 13 && value.codeUnits.every((c) => c >= 48 && c <= 57)) {
    return BarcodeSymbology.code128;
  }
  if (asked == BarcodeSymbology.code39) return asked;
  // Interleaved 2 of 5 is what his own software prints: when it is asked for,
  // it is what goes on the paper, as long as the value is digits.
  if (asked == BarcodeSymbology.itf) {
    return symbologyAccepts(BarcodeSymbology.itf, value)
        ? BarcodeSymbology.itf
        : BarcodeSymbology.code128;
  }
  return isEan13(value) ? BarcodeSymbology.ean13 : BarcodeSymbology.code128;
}

/// What each symbology will and will not carry. A bar the printer draws but no
/// scanner can read is worse than no bar, so a code that does not fit the
/// symbology is refused before the job is built.
bool symbologyAccepts(BarcodeSymbology symbology, String code) {
  switch (symbology) {
    case BarcodeSymbology.code128:
      return true;
    case BarcodeSymbology.itf:
      // Digits only, and at least two of them: an empty pair is not a bar.
      final digits = code.replaceAll(RegExp(r'[^0-9]'), '');
      return digits.length >= 2 && digits.length == code.length;
    case BarcodeSymbology.ean13:
      return RegExp(r'^\d{12,13}$').hasMatch(code);
    case BarcodeSymbology.code39:
      return RegExp(r'^[0-9A-Z\-\. \$/+%]+$').hasMatch(code);
  }
}

/// The largest module width that lets the whole bar, with its quiet zone, sit
/// inside [room] dots. Null when even the narrowest module is too wide: the
/// caller must shorten what the bar carries rather than split it.
BarcodeFit? fitBarcode(
  String value, {
  required int room,
  int quiet = 7,
  int minModule = 2,
  int maxModule = 4,
  BarcodeSymbology? asked,
  bool allowEan = true,
}) {
  if (value.isEmpty) return null;
  if (value.codeUnits.any((c) => c > 126)) return null;
  final symbology = allowEan
      ? symbologyFor(value, asked ?? BarcodeSymbology.code128)
      : (asked == BarcodeSymbology.code39
          ? BarcodeSymbology.code39
          : (asked == BarcodeSymbology.itf
              ? BarcodeSymbology.itf
              : BarcodeSymbology.code128));
  if (!symbologyAccepts(symbology, value)) return null;
  final modules = modulesFor(value, symbology);
  if (modules <= 0 || room <= 0) return null;
  // The white either side is what a scanner needs, so it comes out of the
  // width first: the widest module that still leaves the full quiet zone
  // wins, and a code that cannot have it gets no bar rather than a bar with
  // no white beside it.
  // The full quiet zone when the paper allows, and the least a scanner will
  // forgive (four modules) before the bar is refused outright: a narrower
  // module is worse than no bar, and white is cheaper than thin bars.
  var module = 0;
  for (var white = quiet < 2 ? 2 : quiet; white >= 2; white--) {
    final candidate = room ~/ (modules + white * 2);
    if (candidate >= minModule) {
      module = candidate;
      break;
    }
  }
  if (module < minModule) return null;
  return BarcodeFit(
    value: value,
    symbology: symbology,
    modules: modules,
    module: module > maxModule ? maxModule : module,
  );
}

/// The digits a price makes, in piastres: 87.50 is 8750, and the five places
/// keep 150.00 as 15000 so the field is always the same width.
String? priceDigits(String price) {
  final cleaned = price.replaceAll(RegExp(r'[^0-9.]'), '');
  if (cleaned.isEmpty) return null;
  final value = double.tryParse(cleaned);
  if (value == null || value < 0) return null;
  final piastres = (value * 100).round();
  if (piastres > 99999) return null;
  return piastres.toString().padLeft(5, '0');
}

/// A date the label prints as mm/yyyy or mm/yy, as the four digits MMYY the
/// bar carries.
String? expiryDigits(String expiry) {
  final match = RegExp(r'(\d{1,2})\s*[/\-.]\s*(\d{2,4})').firstMatch(expiry);
  if (match == null) return null;
  final month = int.parse(match.group(1)!);
  if (month < 1 || month > 12) return null;
  final year = match.group(2)!;
  return month.toString().padLeft(2, '0') +
      (year.length == 4 ? year.substring(2) : year);
}

/// What the composite bar carries, so one scan reads the whole label.
///
/// Digits only, in a fixed order, and the first digit says which fields follow
/// — no separator, because a separator costs a code-set switch either side and
/// on a 38 mm label that is the difference between a bar that fits and one that
/// does not:
///
///   1  <code><price, 5 digits in piastres><expiry, 4 digits MMYY>
///   2  <code><price, 5 digits in piastres>
///
/// So a till reads the first digit, then takes the last nine (or five) digits
/// for the price and the expiry, and everything between the first digit and
/// those is the item's code.
String? compositePayload({
  required String code,
  required String price,
  String expiry = '',
  bool withExpiry = true,
}) {
  final digits = code.replaceAll(RegExp(r'\s'), '');
  if (digits.isEmpty || !RegExp(r'^[0-9]+$').hasMatch(digits)) return null;
  final money = priceDigits(price);
  if (money == null) return null;
  final when = withExpiry ? expiryDigits(expiry) : null;
  if (when != null) return '1$digits$money$when';
  return '2$digits$money';
}
