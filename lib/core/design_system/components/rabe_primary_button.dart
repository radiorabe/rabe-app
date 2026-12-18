/// RaBe Primary Button — large, tactile, accent-colored.
///
/// The Play/Pause button is the most prominent interactive element.
/// Design aligned with rabe.ch: bold, high-contrast, rounded,
/// minimum 48×48 tap target (actual size is 72 px for prominence).
library;

import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// A large, circular primary action button in the RaBe style.
///
/// Used for play/pause — the hero interaction of the app.
/// Ensures ≥48×48 tap target and clear semantic labeling.
class RabePrimaryButton extends StatelessWidget {
  const RabePrimaryButton({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.semanticLabel,
    this.size,
  });

  final VoidCallback onPressed;
  final IconData icon;
  final String semanticLabel;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final buttonSize = size ?? RabeSizes.playButtonSize;
    final iconSize = (size ?? RabeSizes.playButtonSize) * 0.5;

    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: RabeColors.accent,
        shape: const CircleBorder(),
        elevation: 0,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: buttonSize,
            height: buttonSize,
            child: Icon(
              icon,
              size: iconSize,
              color: RabeColors.liveBadgeText,
              semanticLabel: semanticLabel,
            ),
          ),
        ),
      ),
    );
  }
}
