/// RaBe Card — a surface container with rounded corners.
///
/// Inspired by the card-like content blocks on rabe.ch:
/// rounded corners (12–16 px), subtle elevation, no sharp edges.
library;

import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// A branded card widget reflecting the rabe.ch block style.
class RabeCard extends StatelessWidget {
  const RabeCard({super.key, required this.child, this.padding, this.color});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: padding ?? const EdgeInsets.all(RabeSpacing.md),
      decoration: BoxDecoration(
        color: color ?? scheme.surface,
        borderRadius: RabeRadius.cardRadius,
      ),
      child: child,
    );
  }
}
