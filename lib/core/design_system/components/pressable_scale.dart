/// Pressable scale animation wrapper.
///
/// Provides a subtle press-down scale animation (1.0 → 0.97) on
/// tap, matching the tactile feel used across RaBe card widgets.
library;

import 'package:material_ui/material_ui.dart';

/// Wraps [child] with a scale-down animation on tap.
///
/// On tap-down the child shrinks to 97 % scale; on release it
/// springs back to full size. If [onTap] is null the animation
/// is disabled and the child renders without the gesture detector
/// wrapper.
class PressableScale extends StatefulWidget {
  const PressableScale({super.key, required this.child, this.onTap});

  /// The widget to wrap with the press animation.
  final Widget child;

  /// Called when the user taps. If null, animation is disabled.
  final VoidCallback? onTap;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      reverseDuration: const Duration(milliseconds: 150),
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 0.97,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;

    return ScaleTransition(
      scale: _scale,
      child: GestureDetector(
        onTapDown: (_) => _controller.forward(),
        onTapUp: (_) => _controller.reverse(),
        onTapCancel: () => _controller.reverse(),
        onTap: widget.onTap,
        child: widget.child,
      ),
    );
  }
}
