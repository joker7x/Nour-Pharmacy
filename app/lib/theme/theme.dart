import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'tokens.dart';

/// Builds the Material theme from the palette, with the iOS type scale and
/// tabular figures for anything that shows money.
ThemeData buildTheme(Palette palette) {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: palette.app,
    colorScheme: ColorScheme.light(
      primary: palette.accent,
      onPrimary: palette.onAccent,
      surface: palette.surface,
      onSurface: palette.ink,
      error: palette.danger,
      outline: palette.line,
    ),
    fontFamily: 'IBM Plex Sans Arabic',
    fontFamilyFallback: const ['SF Arabic', 'Noto Sans Arabic', 'Roboto'],
    // A screen slides in from the side and the one under it moves a little,
    // the way a native app moves. On iOS the same setting brings the edge
    // swipe back with it.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
        TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
      },
    ),
  );

  TextStyle t(double size, FontWeight weight, Color color,
          {double tracking = 0}) =>
      TextStyle(
        fontFamily: 'IBM Plex Sans Arabic',
        fontFamilyFallback: const ['SF Arabic', 'Noto Sans Arabic', 'Roboto'],
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: tracking,
        height: 1.25,
      );

  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      displayLarge: t(40, FontWeight.w700, palette.ink, tracking: -1.7),
      headlineMedium: t(28, FontWeight.w700, palette.ink, tracking: -0.8),
      titleLarge: t(22, FontWeight.w600, palette.ink, tracking: -0.4),
      titleMedium: t(17, FontWeight.w600, palette.ink, tracking: -0.2),
      bodyLarge: t(17, FontWeight.w400, palette.ink),
      bodyMedium: t(15, FontWeight.w400, palette.ink),
      bodySmall: t(13, FontWeight.w400, palette.muted),
      labelLarge: t(15, FontWeight.w600, palette.ink),
      labelSmall: t(11, FontWeight.w500, palette.muted),
    ),
    dividerColor: palette.line,
    dividerTheme: DividerThemeData(
      color: palette.line,
      thickness: 1,
      space: 1,
    ),
    cardTheme: CardThemeData(
      color: palette.surface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: Sizes.navBar,
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: palette.tint,
      indicatorShape: const StadiumBorder(),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: palette.ink,
      contentTextStyle: t(14, FontWeight.w500, palette.surface),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.field),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: palette.app,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      foregroundColor: palette.ink,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: palette.accent,
        foregroundColor: palette.onAccent,
        minimumSize: const Size.fromHeight(Sizes.button),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.button),
        ),
        textStyle: t(16, FontWeight.w600, palette.onAccent),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.surface,
      hintStyle: t(15, FontWeight.w400, palette.muted),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      constraints: const BoxConstraints(minHeight: Sizes.field),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.field),
        borderSide: BorderSide(color: palette.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.field),
        borderSide: BorderSide(color: palette.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.field),
        borderSide: BorderSide(color: palette.accent, width: 1.4),
      ),
    ),
  );
}
