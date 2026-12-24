/// Pulls the rows out of the compact payload one line at a time.
///
/// The payload is a gzipped text file: one record per line, fields separated by
/// tabs. It is never held as one string, so the caller feeds text in chunks of
/// any size and gets each row back as soon as its newline arrives.
class TsvStream {
  TsvStream(this._onRow);

  final void Function(List<String> fields) _onRow;

  String _pending = '';

  void add(String chunk) {
    _pending += chunk;
    var start = 0;
    while (true) {
      final end = _pending.indexOf('\n', start);
      if (end < 0) break;
      var line = _pending.substring(start, end);
      if (line.endsWith('\r')) line = line.substring(0, line.length - 1);
      if (line.isNotEmpty) _onRow(line.split('\t'));
      start = end + 1;
    }
    _pending = start >= _pending.length ? '' : _pending.substring(start);
  }

  /// Anything left when the stream ends without a final newline.
  void close() {
    if (_pending.isEmpty) return;
    final line = _pending;
    _pending = '';
    if (line.isNotEmpty) _onRow(line.split('\t'));
  }
}

/// Undoes the backslash escaping the payload uses inside its name table.
String unescapeField(String text) {
  if (!text.contains(r'\')) return text;
  final out = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    if (char == r'\' && i + 1 < text.length) {
      final next = text[++i];
      out.write(next == 't' ? '\t' : next == 'n' ? '\n' : next);
    } else {
      out.write(char);
    }
  }
  return out.toString();
}
