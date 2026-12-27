import 'package:flutter/material.dart';

/// One palette. Every colour the app draws comes from here, so switching the
/// look is one line at the bottom of this file.
class Palette {
  const Palette({
    required this.name,
    required this.app,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.line,
    required this.accent,
    required this.tint,
    required this.warn,
    required this.danger,
    required this.onAccent,
    this.tonal = const Color(0xFFEDF1F8),
    this.warm = const Color(0xFFFCF0DA),
    this.hot = const Color(0xFFFBE7E4),
    this.onWarm = const Color(0xFF8A5A00),
    this.onHot = const Color(0xFFA32A22),
  });

  final String name;
  final Color app;
  final Color surface;
  final Color ink;
  final Color muted;
  final Color line;
  final Color accent;
  final Color tint;
  final Color warn;
  final Color danger;
  final Color onAccent;

  /// Material 3 tonal container: the hero card and the pill behind an active
  /// tab. Slightly bluer and flatter than [tint].
  final Color tonal;

  /// The two alert containers. [warm] carries amber text, [hot] red text; the
  /// hue is the meaning, not decoration.
  final Color warm;
  final Color hot;
  final Color onWarm;
  final Color onHot;
}

/// 1 - Corely Desktop's own greys with its own blue. Taken from the desktop
/// app's day theme, with green left out.
const Palette corely = Palette(
  name: 'كورلي',
  app: Color(0xFFE8ECF1),
  surface: Color(0xFFFAFBFD),
  ink: Color(0xFF1F2630),
  muted: Color(0xFF485263),
  line: Color(0xFFC9D1DB),
  accent: Color(0xFF2463D4),
  tint: Color(0xFFE4EBFA),
  warn: Color(0xFFC47A06),
  danger: Color(0xFFD23B30),
  onAccent: Color(0xFFFFFFFF),
);

/// 2 - Cool slate with one azure accent.
const Palette slate = Palette(
  name: 'أزرق هادئ',
  app: Color(0xFFEDF1F6),
  surface: Color(0xFFFFFFFF),
  ink: Color(0xFF0F172A),
  muted: Color(0xFF5A6472),
  line: Color(0xFFDCE3EC),
  accent: Color(0xFF0284C7),
  tint: Color(0xFFE2F1FA),
  warn: Color(0xFFB54708),
  danger: Color(0xFFB42318),
  onAccent: Color(0xFFFFFFFF),
);

/// 3 - Monochrome: no accent hue at all, only ink weight and panel greys.
const Palette mono = Palette(
  name: 'أبيض وأسود',
  app: Color(0xFFFFFFFF),
  surface: Color(0xFFF7F7F7),
  ink: Color(0xFF111111),
  muted: Color(0xFF666666),
  line: Color(0xFFE0E0E0),
  accent: Color(0xFF111111),
  tint: Color(0xFFEDEDED),
  warn: Color(0xFFA35B00),
  danger: Color(0xFFB42318),
  onAccent: Color(0xFFFFFFFF),
);

/// 4 - Cream and espresso.
const Palette espresso = Palette(
  name: 'كريمي وبنّي',
  app: Color(0xFFF7F1E7),
  surface: Color(0xFFFFFCF7),
  ink: Color(0xFF241A12),
  muted: Color(0xFF6B5A4C),
  line: Color(0xFFE6D9C6),
  accent: Color(0xFF4A2C1A),
  tint: Color(0xFFEFE3D3),
  warn: Color(0xFF8A5A12),
  danger: Color(0xFF9E2B20),
  onAccent: Color(0xFFFBF6EE),
);

/// 5 - Near-black with one saturated accent.
const Palette ember = Palette(
  name: 'أسود وبرتقالي',
  app: Color(0xFFF2F2F0),
  surface: Color(0xFFFFFFFF),
  ink: Color(0xFF0B0B0C),
  muted: Color(0xFF55555A),
  line: Color(0xFFE2E2DE),
  accent: Color(0xFFF76707),
  tint: Color(0xFFFFF0E4),
  warn: Color(0xFFB45309),
  danger: Color(0xFFB91C1C),
  onAccent: Color(0xFFFFFFFF),
);

/// 6 - Indigo-grey with muted plum.
const Palette plum = Palette(
  name: 'بنفسجي هادئ',
  app: Color(0xFFF4F4F8),
  surface: Color(0xFFFFFFFF),
  ink: Color(0xFF1B1B2A),
  muted: Color(0xFF5B5B72),
  line: Color(0xFFE4E4EE),
  accent: Color(0xFF6D4C7D),
  tint: Color(0xFFF1EAF5),
  warn: Color(0xFF9A5B12),
  danger: Color(0xFFA8382F),
  onAccent: Color(0xFFFFFFFF),
);

/// The board the pharmacist picks sets this line, nothing else.
const Palette kPalette = corely; // palette 1, chosen by the pharmacist 17 Dec 2026

/// iOS-style scale, used everywhere instead of Material's defaults.
class Insets {
  static const double gutter = 14;
  static const double card = 16;
  static const double row = 12;
  static const double tile = 15;
}

/// iOS structure: 22pt continuous cards, 20pt filled controls, full pills.
class Radii {
  static const double card = 22;
  static const double field = 16;
  static const double button = 20;
  static const double sheet = 24;
  static const double pill = 999;
}

/// Heights that keep the same rhythm as the approved screens.
class Sizes {
  static const double button = 54;
  static const double ghostButton = 48;
  static const double field = 50;
  static const double navBar = 66;
  static const double separatorInset = 16;
}


/// The unit money is shown in. It is written once per screen, beside the
/// heading that says what the figure is - not after every number.
const String kCurrency = 'ج.م';
