import 'dart:convert';
import 'dart:typed_data';

/// The TSPL job for one 38 × 25 mm label on the XP-233B.
///
/// ASCII only: the printer's own font has no Arabic in it, so a label that
/// prints his item's Arabic name would come out as boxes. The barcode and the
/// code are digits, and they are what the scanner reads back.
Uint8List labelJob({
  required String barcode,
  required String line,
  int copies = 1,
}) {
  final job = StringBuffer()
    ..writeln('SIZE 38 mm, 25 mm')
    ..writeln('GAP 2 mm, 0 mm')
    ..writeln('DIRECTION 1')
    ..writeln('CLS')
    ..writeln('TEXT 8,6,"3",0,1,1,"$line"')
    ..writeln('BARCODE 8,34,"128",40,0,0,2,2,"$barcode"')
    ..writeln('TEXT 8,86,"2",0,1,1,"$barcode"')
    ..writeln('PRINT $copies,4');
  return Uint8List.fromList(utf8.encode(job.toString()));
}
