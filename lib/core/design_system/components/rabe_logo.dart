/// RaBe Design System — Brand logo widget.
///
/// Renders the official RaBe raven icon as a PNG image from
/// https://rabe.ch. The raven is the core RaBe brand mark and
/// renders reliably on all platforms (Android, iOS, Linux).
///
/// For the full "RaBe" wordmark SVG, see [RabeWordmark].
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../tokens.dart';

/// Asset paths for the RaBe brand images.
abstract final class RabeLogoAssets {
  /// Full RaBe wordmark SVG (monochrome, tintable).
  static const String wordmark = 'assets/images/rabe_logo.svg';

  /// RaBe raven icon (PNG with transparency).
  static const String iconPng = 'assets/images/rabe_icon.png';
}

/// Displays the RaBe raven icon (PNG).
///
/// Uses the raven icon from rabe.ch which renders reliably on all
/// platforms. Automatically tints the icon to match the current
/// theme (light text colour in dark mode, dark in light mode).
/// Override with [color] to force a specific tint.
class RabeLogo extends StatelessWidget {
  const RabeLogo({super.key, this.size = 48, this.color, this.semanticLabel});

  /// The width and height of the logo.
  final double size;

  /// Explicit tint colour. When null, the theme determines the
  /// colour: light text in dark mode, dark text in light mode.
  final Color? color;

  /// Accessible label for the logo image.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? RabeColors.accent;

    return Semantics(
      image: true,
      label: semanticLabel ?? 'RaBe Radio',
      child: ColorFiltered(
        colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
        child: Image.asset(
          RabeLogoAssets.iconPng,
          width: size,
          height: size,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}

/// Displays the full RaBe wordmark SVG (monochrome, tintable).
///
/// Uses a single SVG asset and applies a [ColorFilter] to match the
/// current theme. Best suited for large displays like splash screens
/// or the drawer header.
class RabeWordmark extends StatelessWidget {
  const RabeWordmark({
    super.key,
    this.width = 120,
    this.height,
    this.color,
    this.semanticLabel,
  });

  /// The width of the wordmark.
  final double width;

  /// The height of the wordmark. When null, maintains aspect ratio.
  final double? height;

  /// Explicit tint colour. When null, the theme determines the
  /// colour automatically.
  final Color? color;

  /// Accessible label.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final tint =
        color ??
        (brightness == Brightness.dark
            ? RabeColors.onBackgroundDark
            : RabeColors.onBackgroundLight);

    return Semantics(
      image: true,
      label: semanticLabel ?? 'RaBe Radio',
      child: SvgPicture.asset(
        RabeLogoAssets.wordmark,
        width: width,
        height: height,
        colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
      ),
    );
  }
}
