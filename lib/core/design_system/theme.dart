/// RaBe Design System — Theme
///
/// Builds Material [ThemeData] from [RabeColors] and [RabeTypography].
/// Both light and dark variants reflect the editorial, high-contrast
/// aesthetic of https://rabe.ch.
///
/// Supports dynamic font scaling and dyslexia-friendly font override.
library;

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// The font family name for the dyslexia-friendly option.
const kDyslexiaFontFamily = 'OpenDyslexic';

/// Provides light and dark [ThemeData] aligned with RaBe branding.
///
/// Font scaling is handled globally via [MediaQuery.textScaler]
/// in the app root, so all text (including direct [RabeTypography]
/// usage) scales automatically.
///
/// Set [useDyslexiaFont] to true to switch to OpenDyslexic.
abstract final class RabeTheme {
  // ── Light ──────────────────────────────────
  static ThemeData light({bool useDyslexiaFont = false}) {
    final fontFamily = useDyslexiaFont ? kDyslexiaFontFamily : null;
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: RabeColors.backgroundLight,
      fontFamily: fontFamily,
      colorScheme: const ColorScheme.light(
        primary: RabeColors.accent,
        onPrimary: RabeColors.liveBadgeText,
        surface: RabeColors.surfaceLight,
        //background: RabeColors.backgroundLight,
        onSurface: RabeColors.onSurfaceLight,
        error: RabeColors.error,
        onError: RabeColors.onError,
      ),
      textTheme: _textTheme(RabeColors.onBackgroundLight, fontFamily),
      appBarTheme: AppBarTheme(
        backgroundColor: RabeColors.backgroundLight,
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
      scaffoldBackgroundColor: RabeColors.backgroundDark,
      fontFamily: fontFamily,
      colorScheme: const ColorScheme.dark(
        primary: RabeColors.accent,
        onPrimary: RabeColors.liveBadgeText,
        surface: RabeColors.surfaceDark,
        onSurface: RabeColors.onSurfaceDark,
        error: RabeColors.error,
        onError: RabeColors.onError,
      ),
      textTheme: _textTheme(RabeColors.onBackgroundDark, fontFamily),
      appBarTheme: AppBarTheme(
        backgroundColor: RabeColors.backgroundDark,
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

  // ── Shared text theme ──────────────────────
  // Font sizes are NOT scaled here — scaling is applied globally
  // via MediaQuery.textScaler in the app root widget.
  static TextTheme _textTheme(Color baseColor, String? fontFamily) =>
      rabeTextTheme(baseColor, fontFamily);
}

/// Shared text theme builder used by both [RabeTheme] and
/// `RainbowTheme`. Maps [RabeTypography] styles to Material
/// [TextTheme] slots.
TextTheme rabeTextTheme(Color baseColor, String? fontFamily) => TextTheme(
  headlineLarge: RabeTypography.headline.copyWith(
    color: baseColor,
    fontFamily: fontFamily,
  ),
  headlineMedium: RabeTypography.title.copyWith(
    color: baseColor,
    fontFamily: fontFamily,
  ),
  titleMedium: RabeTypography.subtitle.copyWith(
    color: baseColor,
    fontFamily: fontFamily,
  ),
  bodyMedium: RabeTypography.body.copyWith(
    color: baseColor,
    fontFamily: fontFamily,
  ),
  labelMedium: RabeTypography.label.copyWith(
    color: baseColor,
    fontFamily: fontFamily,
  ),
  labelSmall: RabeTypography.badge.copyWith(
    color: baseColor,
    fontFamily: fontFamily,
  ),
);
