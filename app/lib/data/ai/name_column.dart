
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// The name column of a supplier invoice, cut out of the page and enlarged.
///
/// On the whole page a name is about a sixth of the width, and that is the part
/// a photograph loses first: «هيباماكس بلس كبسول» comes back as «هيباماكس».
/// Cut out and doubled, the letters are four times bigger and the reader gets
/// the name right. The numbers keep coming from the whole page, which reads
/// them right already — this image is asked for names only.
///
/// It is deliberately not a precise crop: the right 45% of the width in an
/// Arabic invoice holds the name column and nothing else that matters.
Uint8List? nameColumnSync(Uint8List bytes) {
  try {
    final page = img.decodeImage(bytes);
    if (page == null) return null;
    final left = (page.width * 0.55).round();
    final column = img.copyCrop(
      page,
      x: left,
      y: 0,
      width: page.width - left,
      height: page.height,
    );
    final bigger = img.copyResize(
      column,
      width: column.width * 2,
      height: column.height * 2,
      interpolation: img.Interpolation.cubic,
    );
    return Uint8List.fromList(img.encodeJpg(bigger, quality: 78));
  } catch (_) {
    return null;
  }
}

/// The same, off the frame that draws the screen: decoding and resizing a
/// photograph of a page is real work and the spinner has to keep moving.
Future<Uint8List?> nameColumn(Uint8List bytes) => compute(nameColumnSync, bytes);
