/// RaBe Pill — a small badge/chip component.
///
/// Used for the "LIVE" badge and similar status indicators.
/// Design: bold text, rounded pill shape, accent background.
/// Never relies on color alone — includes text for meaning.
library;

import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// A pill-shaped badge for status indicators (e.g. LIVE).
///
/// Follows WCAG: never relies on color alone. The text content
/// conveys meaning independently.
class RabePill extends StatelessWidget {
  const RabePill({
    super.key,
    required this.label,
    this.backgroundColor,
    this.textColor,
    this.semanticLabel,
  });

  final String label;
  final Color? backgroundColor;
  final Color? textColor;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? label,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: RabeSpacing.sm + 4,
          vertical: RabeSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: backgroundColor ?? RabeColors.liveBadgeBackground,
          borderRadius: RabeRadius.pillRadius,
        ),
        child: Text(
          label,
          style: RabeTypography.badge.copyWith(
            color: textColor ?? RabeColors.liveBadgeText,
          ),
        ),
      ),
    );
  }
}
