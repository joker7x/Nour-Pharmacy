import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_app/data/build_tag.dart';

/// The tag the launch record carries is the version the build actually is:
/// read from the pubspec, not remembered.
void main() {
  test('build tag equals the pubspec version', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match =
        RegExp(r'^version:\s*(\S+)\s*$', multiLine: true).firstMatch(pubspec);
    expect(match, isNotNull, reason: 'no version: line in pubspec.yaml');
    expect(buildTag, match!.group(1));
  });
}
