/// RaBe Design System — Rainbow Tokens (Queer Mode 🏳️‍🌈)
///
/// Color palette and gradients for the pride rainbow easter egg.
/// Activated when certain predefined shows are live on air.
library;

import 'package:material_ui/material_ui.dart';

/// Rainbow pride colors and gradients for queer mode.
abstract final class RainbowColors {
  // ── Pride flag spectrum ─────────────────────
  static const Color red = Color(0xFFE40303);
  static const Color orange = Color(0xFFFF8C00);
  static const Color yellow = Color(0xFFFFED00);
  static const Color green = Color(0xFF008026);
  static const Color blue = Color(0xFF004DFF);
  static const Color violet = Color(0xFF750787);

  /// The six pride rainbow colors in order.
  static const List<Color> spectrum = [
    red,
    orange,
    yellow,
    green,
    blue,
    violet,
  ];

  /// A softened spectrum for backgrounds (lower opacity).
  static List<Color> get softSpectrum =>
      spectrum.map((c) => c.withValues(alpha: 0.15)).toList();

  // ── Theme accent — rotating or fixed ────────
  /// Primary accent for queer mode (warm pink/magenta).
  static const Color accent = Color(0xFFE040A0);
  static const Color accentDark = Color(0xFFD03090);

  // ── Surface tints ───────────────────────────
  /// Light mode background with subtle rainbow warmth.
  static const Color backgroundLight = Color(0xFFFFF5F8);
  static const Color surfaceLight = Color(0xFFFFFFFF);

  /// Dark mode background with subtle rainbow depth.
  static const Color backgroundDark = Color(0xFF1A1018);
  static const Color surfaceDark = Color(0xFF241A22);

  // ── Gradients ───────────────────────────────

  /// Full horizontal rainbow gradient for decorative elements.
  static const LinearGradient horizontal = LinearGradient(colors: spectrum);

  /// Vertical rainbow gradient (top to bottom).
  static const LinearGradient vertical = LinearGradient(
    colors: spectrum,
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  /// Subtle diagonal rainbow for glow/overlay effects.
  static LinearGradient get glowGradient => LinearGradient(
    colors: spectrum.map((c) => c.withValues(alpha: 0.4)).toList(),
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Very subtle sweep gradient for background shimmer.
  static LinearGradient get shimmerGradient => LinearGradient(
    colors: spectrum.map((c) => c.withValues(alpha: 0.08)).toList(),
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
