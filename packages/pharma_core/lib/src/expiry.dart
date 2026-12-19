/// A month kept as `2027-06` becomes the first day of that month, which is the
/// shape every date in the store uses. A full date is returned as it is.
String expiryAsDate(String raw) {
  final text = raw.trim();
  if (RegExp(r'^\d{4}-\d{1,2}$').hasMatch(text)) {
    final parts = text.split('-');
    return '${parts[0]}-${parts[1].padLeft(2, '0')}-01';
  }
  return text;
}
