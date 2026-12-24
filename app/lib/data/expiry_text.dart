import 'package:flutter/services.dart';

/// Expiry dates as his invoices and his shelf write them: MM/YYYY.
///
/// The store keeps the month and the year only — `2027-06` — because a day has
/// no meaning for an expiry. The catalog's own dates carry a day; it is dropped
/// the moment one of them reaches a line.

/// MM/YYYY, from any shape the store or the catalog keeps. An empty string
/// stays empty: unknown is not a date.
String expiryLabel(String raw) {
  final ym = _ymFrom(raw);
  if (ym == null) return '';
  final parts = ym.split('-');
  return '${parts[1]}/${parts[0]}';
}

/// Reads what he typed into `YYYY-MM`, or null when it cannot be read as a
/// month. `0128`, `012028`, `1/28` and `15/06/2027` all read as a month.
String? parseExpiry(String typed) => _ymFrom(typed);

/// The date the item keeps, from a month: the first day of that month, which
/// is how the catalog's own dates are shaped.
String expiryToDate(String raw) {
  final ym = _ymFrom(raw);
  return ym == null ? raw : '$ym-01';
}

/// Typing a month and a year into one field.
///
/// He can type the slash himself: the digits before it are the month and the
/// digits after it are the year. Without a slash the month takes two digits
/// and the year takes the rest. The month is padded to two digits as soon as
/// the year has two, a two-digit year becomes 20YY, and the total never passes
/// six digits, so a day has nowhere to go.
class ExpiryInputFormatter extends TextInputFormatter {
  ExpiryInputFormatter({String initial = ''}) {
    final ym = _ymFrom(initial);
    if (ym != null) {
      final parts = ym.split('-');
      _year = parts[0];
      _month = parts[1];
    }
  }

  String _month = '';
  String _year = '';
  bool _slash = false;

  /// What the field holds right now.
  String get text => _render();

  /// Called when the field loses focus: a year of two digits becomes 20YY.
  String complete() {
    if (_year.length == 2) _year = '20$_year';
    return _render();
  }

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.startsWith(oldValue.text)) {
      _type(newValue.text.substring(oldValue.text.length));
    } else if (oldValue.text.startsWith(newValue.text)) {
      _back(oldValue.text.length - newValue.text.length);
    } else {
      _reset(newValue.text);
    }
    final shown = _render();
    return TextEditingValue(
      text: shown,
      selection: TextSelection.collapsed(offset: shown.length),
    );
  }

  void _type(String added) {
    for (final char in added.split('')) {
      if (char == '/') {
        if (_month.isNotEmpty && _year.isEmpty) _slash = true;
        continue;
      }
      if (!RegExp(r'[0-9]').hasMatch(char)) continue;
      if (_slash || _month.length >= 2) {
        if (_year.length < 4) _year += char;
      } else {
        _month += char;
      }
    }
  }

  void _back(int removed) {
    for (var i = 0; i < removed; i++) {
      if (_year.isNotEmpty) {
        _year = _year.substring(0, _year.length - 1);
      } else if (_slash) {
        _slash = false;
      } else if (_month.isNotEmpty) {
        _month = _month.substring(0, _month.length - 1);
      }
    }
  }

  void _reset(String raw) {
    _month = '';
    _year = '';
    _slash = false;
    final ym = _ymFrom(raw);
    if (ym != null) {
      final parts = ym.split('-');
      _year = parts[0];
      _month = parts[1];
      return;
    }
    _type(raw);
  }

  String _render() {
    if (_month.isEmpty) return '';
    final monthShown = _year.length >= 2 ? _month.padLeft(2, '0') : _month;
    if (_year.isEmpty) return _slash ? '$monthShown/' : monthShown;
    final yearShown =
        (_year.length == 2 && _month.length == 2) ? '20$_year' : _year;
    return '$monthShown/$yearShown';
  }
}

String? _ymFrom(String raw) {
  var text = _asciiDigits(raw).trim();
  if (text.isEmpty) return null;
  text = text.replaceAll(RegExp(r'\s+'), '');

  // 2027-06, 2027-6, 2027-06-15 — what the catalog and the database keep.
  final iso = RegExp(r'^(\d{4})-(\d{1,2})(?:-(\d{1,2}))?$').firstMatch(text);
  if (iso != null) {
    final month = int.parse(iso.group(2)!);
    if (month < 1 || month > 12) return null;
    return _ym(int.parse(iso.group(1)!), month);
  }

  // 15/06/2027, 06/2027, 1/28
  if (text.contains('/') || text.contains('-')) {
    final parts =
        text.split(RegExp(r'[/-]')).where((p) => p.isNotEmpty).toList();
    if (parts.length == 3) {
      final month = int.tryParse(parts[1]);
      final year = _year(parts[2]);
      if (month == null || year == null || month < 1 || month > 12) return null;
      return _ym(year, month);
    }
    if (parts.length == 2) {
      final month = int.tryParse(parts[0]);
      final year = _year(parts[1]);
      if (month == null || year == null || month < 1 || month > 12) return null;
      return _ym(year, month);
    }
    return null;
  }

  if (!RegExp(r'^\d+$').hasMatch(text)) return null;
  if (text.length == 4) {
    // 0128 → January 2028
    final month = int.parse(text.substring(0, 2));
    final year = 2000 + int.parse(text.substring(2));
    if (month < 1 || month > 12) return null;
    return _ym(year, month);
  }
  if (text.length == 6) {
    // 012028 → January 2028
    final month = int.parse(text.substring(0, 2));
    final year = int.parse(text.substring(2));
    if (month < 1 || month > 12) return null;
    return _ym(year, month);
  }
  if (text.length == 8) {
    // 15062027 → June 2027
    final month = int.parse(text.substring(2, 4));
    final year = int.parse(text.substring(4));
    if (month < 1 || month > 12) return null;
    return _ym(year, month);
  }
  return null;
}

int? _year(String raw) {
  final value = int.tryParse(raw);
  if (value == null) return null;
  if (raw.length <= 2) return 2000 + value;
  if (value < 1900 || value > 2200) return null;
  return value;
}

String _ym(int year, int month) =>
    '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';

String _asciiDigits(String text) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  final out = StringBuffer();
  for (final rune in text.runes) {
    final char = String.fromCharCode(rune);
    final a = arabic.indexOf(char);
    if (a >= 0) {
      out.write(a);
      continue;
    }
    final p = persian.indexOf(char);
    out.write(p >= 0 ? p : char);
  }
  return out.toString();
}
