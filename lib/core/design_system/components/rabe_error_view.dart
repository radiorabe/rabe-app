/// Reusable error view widget.
///
/// A centered error state with an icon, message, and retry button.
/// Used across archive, program, and other screens that display
/// network errors or loading failures.
library;

import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// A centered error view with an icon, message, and retry action.
///
/// Consistent error presentation aligned with the RaBe editorial
/// style: generous whitespace, muted icon, clear retry action.
class RabeErrorView extends StatelessWidget {
  const RabeErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    required this.retryLabel,
    this.icon = Icons.wifi_off_rounded,
    this.iconSize = 48,
  });

  /// The error message displayed below the icon.
  final String message;

  /// Called when the user taps the retry button.
  final VoidCallback onRetry;

  /// Label for the retry button.
  final String retryLabel;

  /// Icon to display above the message.
  final IconData icon;

  /// Size of the icon.
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(RabeSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: iconSize,
              color: scheme.onSurface.withValues(alpha: 0.3),
            ),
            const SizedBox(height: RabeSpacing.md),
            Text(
              message,
              style: RabeTypography.body.copyWith(
                color: scheme.onSurface.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: RabeSpacing.md),
            TextButton(
              onPressed: onRetry,
              child: Text(
                retryLabel,
                style: RabeTypography.subtitle.copyWith(
                  color: RabeColors.accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
