import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// A photograph of a page, made small enough to leave the shop on a slow line,
/// and the name column cut out of it.
///
/// Two things cost him time on a mobile connection: the size of what he uploads
/// and how long the reader takes. A page straight off the camera is two to
/// three megabytes; at sixteen hundred pixels and eighty percent it is a fifth
/// of that and the reader still sees every printed line. The name column is cut
/// from that same smaller copy, because a name is the part a photograph loses
/// first: «هيباماكس بلس كبسول» comes back as «هيباماكس» from the whole page and
/// right from the column.
const int kMaxSide = 1600;
const int kPhotoQuality = 80;

/// Both copies, made from one decode: the page to send, and its name column.
Map<String, Uint8List?> prepareSync(Uint8List bytes) {
  final page = img.decodeImage(bytes);
  if (page == null) return {'photo': bytes, 'names': null};
  final longest = page.width > page.height ? page.width : page.height;
  final scale = longest > kMaxSide ? kMaxSide / longest : 1.0;
  final small = scale < 1
      ? img.copyResize(
          page,
          width: (page.width * scale).round(),
          height: (page.height * scale).round(),
          interpolation: img.Interpolation.average,
        )
      : page;
  final photo = Uint8List.fromList(img.encodeJpg(small, quality: kPhotoQuality));
  // The column is cut from the photograph itself, not from the shrunken copy:
  // a name enlarged from a small copy is only a blurrier name, and the names
  // are the whole reason the column is sent at all.
  return {'photo': photo, 'names': columnOf(page)};
}

/// The right 45% of the width in an Arabic invoice is the name column, and
/// doubling it makes the letters four times the area. It is deliberately not a
/// precise crop: precision is not what the reader is short of.
Uint8List? columnOf(img.Image page) {
  try {
    final left = (page.width * 0.55).round();
    final column = img.copyCrop(
      page,
      x: left,
      y: 0,
      width: page.width - left,
      height: page.height,
    );
    // Doubled, which is what the reader needs: at one and a half the names came
    // back as «ايبراكارد» and «ديلتافيد» where doubling read them right. The
    // bytes are saved in the quality instead, where nothing is lost that the
    // reader uses.
    final bigger = img.copyResize(
      column,
      width: column.width * 2,
      height: column.height * 2,
      interpolation: img.Interpolation.cubic,
    );
    return Uint8List.fromList(img.encodeJpg(bigger, quality: 72));
  } catch (_) {
    return null;
  }
}

/// The same, off the frame that draws the screen: decoding and resizing a
/// photograph of a page is real work and the spinner has to keep moving.
Future<Map<String, Uint8List?>> preparePhoto(Uint8List bytes) =>
    compute(prepareSync, bytes);
