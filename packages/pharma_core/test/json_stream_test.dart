import 'dart:io';

import 'package:pharma_core/pharma_core.dart';
import 'package:test/test.dart';

void main() {
  test('objects come out of chunks that split anywhere', () {
    const doc = '{"v":[{"id":1,"n":"a"},{"id":2,"n":"b"}],"t":[{"no":"x"}],"p":[]}';
    for (final size in [1, 2, 3, 5, 7, 13, 64]) {
      final seen = <String, List<Map<String, dynamic>>>{};
      final stream = JsonObjectStream((section, object) {
        seen.putIfAbsent(section, () => []).add(object);
      });
      for (var i = 0; i < doc.length; i += size) {
        stream.add(doc.substring(i, i + size > doc.length ? doc.length : i + size));
      }
      expect(seen['v'], hasLength(2), reason: 'chunk $size');
      expect(seen['t'], hasLength(1), reason: 'chunk $size');
      expect(seen['v']!.first['n'], 'a');
    }
  });

  test('his whole export comes through, and adds up', () {
    final file = File('/downloads/pharmafly-history-v1.json-18ec3090.gz');
    if (!file.existsSync()) {
      markTestSkipped('export not on this box');
      return;
    }
    final seen = <String, int>{};
    var salesTotal = 0.0;
    var purchaseTotal = 0.0;
    final stream = JsonObjectStream((section, object) {
      seen[section] = (seen[section] ?? 0) + 1;
      final gt = (object['gt'] as num?)?.toDouble() ?? 0;
      if (section == 't' && object['ty'] == 'cash') salesTotal += gt;
      if (section == 'p') purchaseTotal += gt;
    });
    final bytes = file.openSync().readSync(file.lengthSync());
    final text = gzip.decode(bytes);
    for (var i = 0; i < text.length; i += 65536) {
      stream.add(String.fromCharCodes(
          text, i, i + 65536 > text.length ? text.length : i + 65536));
    }
    expect(seen['v'], 584);
    expect(seen['t'], 49250);
    expect(seen['p'], 1718);
    expect(salesTotal.toStringAsFixed(2), '6205662.50');
    expect(purchaseTotal.toStringAsFixed(2), '4726959.64');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
