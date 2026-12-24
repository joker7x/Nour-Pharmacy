import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// How long the shipped database takes to unpack into place on a first run.
void main() {
  test('unpacking the shipped database', () {
    final bytes = File('assets/pharmacy-base.sqlite.gz').readAsBytesSync();
    final watch = Stopwatch()..start();
    final unpacked = gzip.decode(bytes);
    watch.stop();
    File('/tmp/unpacked-check.sqlite').writeAsBytesSync(unpacked);
    // ignore: avoid_print
    print('COPY gunzip=${watch.elapsedMilliseconds}ms '
        'bytes=${unpacked.length}');
    expect(unpacked.length, greaterThan(1000000));
  });
}
