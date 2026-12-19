import 'dart:convert';
import 'dart:io';

import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

void main() {
  test('rows come out of chunks that split anywhere', () {
    const text = 'H\t2\t3\nN\ta\nN\tb\nN\tc\nt\t1\t2\t3\nL\tx\ty\n';
    for (final size in [1, 2, 3, 5, 7, 13, 64]) {
      final rows = <List<String>>[];
      final stream = TsvStream(rows.add);
      for (var i = 0; i < text.length; i += size) {
        stream.add(text.substring(
            i, i + size > text.length ? text.length : i + size));
      }
      stream.close();
      expect(rows, hasLength(6), reason: 'chunk $size');
      expect(rows.first, ['H', '2', '3'], reason: 'chunk $size');
      expect(rows.last, ['L', 'x', 'y'], reason: 'chunk $size');
    }
  });

  test('a field keeps its tabs and newlines through the name table', () {
    expect(unescapeField(r'a\tb\nc'), 'a\tb\nc');
    expect(unescapeField('plain'), 'plain');
    expect(unescapeField(r'back\\slash'), r'back\slash');
  });

  test('his payload reads as rows, and the counts are his', () {
    final file = File('../../app/assets/pharmafly-history-v2.tsv.gz');
    if (!file.existsSync()) {
      markTestSkipped('the payload is not on this box');
      return;
    }
    final text = utf8.decode(gzip.decode(file.readAsBytesSync()));
    final counts = <String, int>{};
    final stream = TsvStream((fields) {
      counts[fields.first] = (counts[fields.first] ?? 0) + 1;
    });
    const size = 65536;
    for (var i = 0; i < text.length; i += size) {
      stream.add(
          text.substring(i, i + size > text.length ? text.length : i + size));
    }
    stream.close();
    expect(counts['v'], 584);
    expect(counts['t'], 49250);
    expect(counts['L'], 128705);
    expect(counts['p'], 1718);
    expect(counts['P'], 25071);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
