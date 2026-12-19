import 'dart:convert';

/// Pulls the objects out of a big JSON document one at a time.
///
/// The PharmaFly export is 24.6 MB of `{"v":[...],"t":[...],"p":[...]}`. It is
/// never held as one string: the caller feeds text in chunks and gets each
/// object back as soon as its closing brace arrives.
class JsonObjectStream {
  JsonObjectStream(this._onObject);

  final void Function(String section, Map<String, dynamic> object) _onObject;

  /// How many objects have been handed out, by section.
  final Map<String, int> counts = {};

  String _pending = '';
  String? _section;
  bool _inArray = false;
  int _brace = 0;
  bool _inString = false;
  bool _escape = false;

  void add(String chunk) {
    _pending += chunk;
    var i = 0;
    while (i < _pending.length) {
      final char = _pending[i];

      if (_inString) {
        if (_escape) {
          _escape = false;
        } else if (char == r'\') {
          _escape = true;
        } else if (char == '"') {
          _inString = false;
        }
        i++;
        continue;
      }

      if (char == '"') {
        // A quoted name while no array is open is a section key.
        final end = _pending.indexOf('"', i + 1);
        if (end < 0) break; // the key continues in the next chunk
        if (!_inArray && _brace == 0) _section = _pending.substring(i + 1, end);
        i = end + 1;
        continue;
      }

      if (char == '[') {
        _inArray = true;
        i++;
        continue;
      }

      if (char == '{') {
        // Only the objects inside an array are handed out; the document's own
        // outer braces are structure, not data.
        if (!_inArray) {
          i++;
          continue;
        }
        _brace++;
        if (_brace == 1) {
          final end = _findObjectEnd(_pending, i);
          if (end < 0) {
            // The object continues in the next chunk: nothing of it has been
            // consumed yet, so the next piece is read from its opening brace.
            _brace = 0;
            break;
          }
          final raw = _pending.substring(i, end + 1);
          final decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic> && _section != null) {
            counts[_section!] = (counts[_section!] ?? 0) + 1;
            _onObject(_section!, decoded);
          }
          _brace = 0;
          i = end + 1;
          continue;
        }
        i++;
        continue;
      }

      if (char == ']') {
        _inArray = false;
        i++;
        continue;
      }

      i++;
    }
    _pending = i >= _pending.length ? '' : _pending.substring(i);
  }

  /// The index of the brace that closes the object opening at [start], or -1
  /// when the chunk ends before the object does.
  int _findObjectEnd(String text, int start) {
    var depth = 0;
    var inString = false;
    var escape = false;
    for (var i = start; i < text.length; i++) {
      final char = text[i];
      if (inString) {
        if (escape) {
          escape = false;
        } else if (char == r'\') {
          escape = true;
        } else if (char == '"') {
          inString = false;
        }
        continue;
      }
      if (char == '"') {
        inString = true;
      } else if (char == '{') {
        depth++;
      } else if (char == '}') {
        depth--;
        if (depth == 0) return i;
      }
    }
    return -1;
  }
}
