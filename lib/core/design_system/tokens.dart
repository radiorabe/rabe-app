/// RaBe Design System — Tokens
///
/// Design tokens derived from the visual language of https://rabe.ch:
/// - Editorial, bold, high-contrast aesthetic
/// - Warm near-white / near-black palette
/// - Teal/green accent inspired by RaBe branding
/// - Generous whitespace and large headings
/// - Rounded corners (12–16 px), no sharp edges
library;

import 'package:material_ui/material_ui.dart';

// ──────────────────────────────────────────────
// COLORS
// ──────────────────────────────────────────────

/// RaBe brand colors aligned with https://rabe.ch.
abstract final class RabeColors {
  // Accent — the distinctive RaBe teal, used sparingly.
  // Active/pressed state: rgba(0,201,191,1.00) = #00C9BF
  static const Color accent = Color(0xFF00C9BF);
  static const Color accentDark = Color(0xFF00B0A7);

  // Light mode surfaces — light teal-tinted background inspired by rabe.ch.
  static const Color backgroundLight = Color(0xFFF0F7F6);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color onBackgroundLight = Color(0xFF1A1A1A);
  static const Color onSurfaceLight = Color(0xFF2D2D2D);
  // Contrast ≥ 4.5:1 against backgroundLight (#F0F7F6).
  static const Color subtitleLight = Color(0xFF545454);

  // Dark mode surfaces — deep near-black for contrast.
  static const Color backgroundDark = Color(0xFF121212);
  static const Color surfaceDark = Color(0xFF1E1E1E);
  static const Color onBackgroundDark = Color(0xFFF5F5F5);
  static const Color onSurfaceDark = Color(0xFFE0E0E0);
  static const Color subtitleDark = Color(0xFF9E9E9E);

  // Semantic
  static const Color error = Color(0xFFCF4545);
  static const Color onError = Color(0xFFFFFFFF);

  // Live badge — dark text on accent teal for WCAG AA contrast.
  static const Color liveBadgeBackground = accent;
  static const Color liveBadgeText = Color(0xFF003331);
}

// ──────────────────────────────────────────────
// SPACING
// ──────────────────────────────────────────────

/// Spacing scale — generous whitespace is a core trait of rabe.ch.
abstract final class RabeSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
  static const double xxxl = 64;
}

// ──────────────────────────────────────────────
// RADII
// ──────────────────────────────────────────────

/// Rounded corners — 12–16 px as per rabe.ch card style.
abstract final class RabeRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;

  static BorderRadius get cardRadius => BorderRadius.circular(lg);
  static BorderRadius get pillRadius => BorderRadius.circular(xl);
  static BorderRadius get coverRadius => BorderRadius.circular(md);
}

// ──────────────────────────────────────────────
// TYPOGRAPHY
// ──────────────────────────────────────────────

/// Typography scale — headlines feel like headlines, not labels.
/// Uses system fonts with heavy/bold weights for titles (editorial feel).
abstract final class RabeTypography {
  // Headline — large, bold, editorial.
  static const TextStyle headline = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    height: 1.2,
  );

  // Title — secondary heading.
  static const TextStyle title = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    height: 1.3,
  );

  // Subtitle — metadata, artist/show info.
  static const TextStyle subtitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );

  // Body — general text.
  static const TextStyle body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  // Label — small supporting text.
  static const TextStyle label = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.8,
    height: 1.3,
  );

  // Pill / badge text.
  static const TextStyle badge = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.2,
    height: 1.0,
  );
}

// ──────────────────────────────────────────────
// SIZES
// ──────────────────────────────────────────────

/// Component sizes — ensuring ≥48×48 tap targets and prominent controls.
abstract final class RabeSizes {
  static const double playButtonSize = 72;
  static const double playButtonIconSize = 36;
  static const double coverArtMaxSize = 320;
  static const double minTapTarget = 48;
  static const double settingsIconSize = 24;
}

// ──────────────────────────────────────────────
// COLOR SCHEME HELPERS
// ──────────────────────────────────────────────

/// Semantic color accessors on [ColorScheme] for common text styles.
extension RabeSchemeColors on ColorScheme {
  /// Subtitle / secondary text color (matches existing opacity patterns).
  Color get subtitleColor => onSurface.withValues(alpha: 0.6);

  /// Hint / caption text color — slightly softer than subtitle.
  Color get hintColor => onSurface.withValues(alpha: 0.45);

  /// Faint divider / border color.
  Color get borderColor => onSurface.withValues(alpha: 0.08);
}
