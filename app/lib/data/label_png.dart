import 'dart:typed_data';
import 'dart:ui' as ui;

import 'label_bitmap.dart';

/// Turns the packed rows back into a picture, so the label can be looked at
/// without a printer.
Future<Uint8List> dotsToPng(Uint8List rows) async {
  final pixels = Uint8List(kLabelDotsWide * kLabelDotsHigh * 4);
  for (var y = 0; y < kLabelDotsHigh; y++) {
    for (var x = 0; x < kLabelDotsWide; x++) {
      final ink = rows[y * kLabelRowBytes + (x >> 3)] & (0x80 >> (x & 7)) != 0;
      final at = (y * kLabelDotsWide + x) * 4;
      final value = ink ? 0 : 255;
      pixels[at] = value;
      pixels[at + 1] = value;
      pixels[at + 2] = value;
      pixels[at + 3] = 255;
    }
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(pixels);
  final descriptor = ui.ImageDescriptor.raw(
    buffer,
    width: kLabelDotsWide,
    height: kLabelDotsHigh,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final codec = await descriptor.instantiateCodec();
  final frame = await codec.getNextFrame();
  final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
  frame.image.dispose();
  codec.dispose();
  descriptor.dispose();
  return data!.buffer.asUint8List();
}
