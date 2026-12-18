/// RaBe Design System — Rainbow Theme (Queer Mode 🏳️‍🌈)
///
/// Builds Material [ThemeData] variants with pride rainbow accents.
/// Used when queer mode is active (certain shows are live).
library;

import 'package:material_ui/material_ui.dart';

import 'rainbow_tokens.dart';
import 'theme.dart';
import 'tokens.dart';

/// Provides light and dark [ThemeData] for queer mode.
///
/// Preserves the editorial RaBe feel but swaps the teal accent
/// for a warm pride-pink and tints surfaces with subtle warmth.
abstract final class RainbowTheme {
  // ── Light ──────────────────────────────────
  static ThemeData light({bool useDyslexiaFont = false}) {
    final fontFamily = useDyslexiaFont ? kDyslexiaFontFamily : null;
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: RainbowColors.backgroundLight,
      fontFamily: fontFamily,
      colorScheme: const ColorScheme.light(
        primary: RainbowColors.accent,
        onPrimary: Colors.white,
        surface: RainbowColors.surfaceLight,
        onSurface: RabeColors.onSurfaceLight,
        error: RabeColors.error,
        onError: RabeColors.onError,
      ),
      textTheme: rabeTextTheme(RabeColors.onBackgroundLight, fontFamily),
      appBarTheme: AppBarTheme(
        backgroundColor: RainbowColors.backgroundLight,
        foregroundColor: RabeColors.onBackgroundLight,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: RabeColors.onBackgroundLight,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      iconTheme: const IconThemeData(color: RabeColors.onBackgroundLight),
      splashFactory: InkSparkle.splashFactory,
    );
  }

  // ── Dark ───────────────────────────────────
  static ThemeData dark({bool useDyslexiaFont = false}) {
    final fontFamily = useDyslexiaFont ? kDyslexiaFontFamily : null;
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: RainbowColors.backgroundDark,
      fontFamily: fontFamily,
      colorScheme: const ColorScheme.dark(
        primary: RainbowColors.accent,
        onPrimary: Colors.white,
        surface: RainbowColors.surfaceDark,
        onSurface: RabeColors.onSurfaceDark,
        error: RabeColors.error,
        onError: RabeColors.onError,
      ),
      textTheme: rabeTextTheme(RabeColors.onBackgroundDark, fontFamily),
      appBarTheme: AppBarTheme(
        backgroundColor: RainbowColors.backgroundDark,
        foregroundColor: RabeColors.onBackgroundDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: RabeColors.onBackgroundDark,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      iconTheme: const IconThemeData(color: RabeColors.onBackgroundDark),
      splashFactory: InkSparkle.splashFactory,
    );
  }
}
