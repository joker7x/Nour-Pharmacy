/// Expiry dates as his invoices and his shelf write them: MM/YYYY.
///
/// The catalog and the database keep them as yyyy-MM-dd, so this is the one
/// place that turns one into the other. Typing is faster than tapping: 0128,
/// 012028, 1/28 and 15/06/2027 all read as a month, and no calendar sheet
/// stands between him and the field.
String expiryLabel(String raw) {
  final iso = _isoFrom(raw);
  if (iso == null) return raw;
  final parts = iso.split('-');
  if (parts.length < 2) return raw;
  return '${parts[1]}/${parts[0]}';
}

/// Reads what he typed into the ISO date the store keeps, or null when it
/// cannot be read as a month.
String? parseExpiry(String typed) => _isoFrom(typed);

String? _isoFrom(String raw) {
  var text = raw.trim();
  if (text.isEmpty) return null;
  text = _asciiDigits(text).replaceAll(RegExp(r'\s+'), '');

  // What the catalog and the database already keep.
  final iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
  if (iso != null) {
    final month = int.parse(iso.group(2)!);
    if (month < 1 || month > 12) return null;
    return _iso(int.parse(iso.group(1)!), month);
  }

  // 15/06/2027, 15-6-2027, 06/2027, 6-2027
  if (text.contains('/') || text.contains('-')) {
    final parts = text.split(RegExp(r'[/-]')).where((p) => p.isNotEmpty).toList();
    if (parts.length == 3) {
      final day = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final year = _year(parts[2]);
      if (day == null || month == null || year == null) return null;
      if (day < 1 || day > 31 || month < 1 || month > 12) return null;
      return _iso(year, month);
    }
    if (parts.length == 2) {
      final month = int.tryParse(parts[0]);
      final year = _year(parts[1]);
      if (month == null || year == null || month < 1 || month > 12) return null;
      return _iso(year, month);
    }
    return null;
  }

  if (!RegExp(r'^\d+$').hasMatch(text)) return null;
  if (text.length == 4) {
    // 0128 → January 2028
    final month = int.parse(text.substring(0, 2));
    final year = 2000 + int.parse(text.substring(2));
    if (month < 1 || month > 12) return null;
    return _iso(year, month);
  }
  if (text.length == 6) {
    // 012028 → January 2028
    final month = int.parse(text.substring(0, 2));
    final year = int.parse(text.substring(2));
    if (month < 1 || month > 12) return null;
    return _iso(year, month);
  }
  if (text.length == 8) {
    // 15062027 → June 2027
    final day = int.parse(text.substring(0, 2));
    final month = int.parse(text.substring(2, 4));
    final year = int.parse(text.substring(4));
    if (day < 1 || day > 31 || month < 1 || month > 12) return null;
    return _iso(year, month);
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

String _iso(int year, int month) =>
    '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-01';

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
