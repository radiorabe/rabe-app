/// Queer Mode — Rainbow Glow Overlay.
///
/// When queer mode is active, wraps the entire app to add:
/// 1. A subtle animated rainbow border/shimmer at the top of the screen
/// 2. A rainbow ripple glow on every tap interaction
///
/// The effect is intentionally subtle — celebratory but not distracting.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/rainbow_tokens.dart';

/// Wraps child content and overlays a subtle rainbow glow on every tap.
///
/// When [active] is false, this widget is a transparent pass-through.
class RainbowGlowOverlay extends StatefulWidget {
  const RainbowGlowOverlay({
    super.key,
    required this.active,
    required this.child,
  });

  /// Whether the rainbow effects are active.
  final bool active;

  /// The app content to wrap.
  final Widget child;

  @override
  State<RainbowGlowOverlay> createState() => _RainbowGlowOverlayState();
}

class _RainbowGlowOverlayState extends State<RainbowGlowOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    );
    if (widget.active) {
      _shimmerController.repeat();
    }
  }

  @override
  void didUpdateWidget(RainbowGlowOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _shimmerController.repeat();
    } else if (!widget.active && oldWidget.active) {
      _shimmerController.stop();
      _shimmerController.reset();
    }
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  /// Tracks active tap glow ripples.
  final List<_RippleData> _ripples = [];

  void _addRipple(Offset position) {
    if (!widget.active) return;
    setState(() {
      _ripples.add(_RippleData(position: position));
    });
  }

  void _removeRipple(_RippleData ripple) {
    if (mounted) {
      setState(() {
        _ripples.remove(ripple);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;

    return Stack(
      children: [
        // The app content with tap detection for glow ripples.
        Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (event) => _addRipple(event.position),
          child: widget.child,
        ),

        // Animated rainbow shimmer bar at the very top of the screen.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 4,
          child: AnimatedBuilder(
            animation: _shimmerController,
            builder: (context, _) {
              return CustomPaint(
                painter: _RainbowBarPainter(progress: _shimmerController.value),
              );
            },
          ),
        ),

        // Rainbow glow ripples from taps.
        for (final ripple in List.of(_ripples))
          _RainbowRipple(
            key: ValueKey(ripple),
            data: ripple,
            onComplete: () => _removeRipple(ripple),
          ),
      ],
    );
  }
}

/// Data class for a single tap ripple.
class _RippleData {
  _RippleData({required this.position})
    : goesRight = _random.nextBool(),
      // Random tilt between -30° and +30° — enough to look playful
      // but never so much that the arc flips upside down.
      tiltAngle = (_random.nextDouble() - 0.5) * (math.pi / 3);

  /// Where the tap occurred.
  final Offset position;

  /// Whether the rainbow walks to the right (or left).
  final bool goesRight;

  /// Random tilt of the walk path in radians (±30° max).
  final double tiltAngle;

  static final _random = math.Random();
}

/// Animated rainbow that draws a bow, then "walks" sideways by
/// drawing a second bow while erasing the first.
class _RainbowRipple extends StatefulWidget {
  const _RainbowRipple({
    super.key,
    required this.data,
    required this.onComplete,
  });

  final _RippleData data;
  final VoidCallback onComplete;

  @override
  State<_RainbowRipple> createState() => _RainbowRippleState();
}

class _RainbowRippleState extends State<_RainbowRipple>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  /// How many bows are needed to reach the screen edge.
  int _bowCount = 3;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(
          // Duration is set in didChangeDependencies once we know the screen size.
          duration: const Duration(milliseconds: 4400),
          vsync: this,
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            widget.onComplete();
          }
        });

    // Start after the first frame so we can calculate the screen-aware
    // duration in didChangeDependencies / build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _calculateBowCount();
      _controller.forward();
    });
  }

  void _calculateBowCount() {
    final screenWidth = MediaQuery.of(context).size.width;
    const bowDiameter = 2 * (65.0 + 5 * 5.0 / 2); // 2 * midRadius
    final tapX = widget.data.position.dx;

    // Distance from tap to the screen edge in the walk direction.
    final distanceToEdge = widget.data.goesRight ? screenWidth - tapX : tapX;

    // Number of bows to cover that distance (at least 2 for the walk effect).
    _bowCount = (distanceToEdge / bowDiameter).ceil().clamp(2, 12);

    // Keep a consistent speed per bow (~500ms per bow cycle).
    const msPerBow = 500;
    _controller.duration = Duration(milliseconds: _bowCount * msPerBow);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _RainbowWalkPainter(
                origin: widget.data.position,
                goesRight: widget.data.goesRight,
                tiltAngle: widget.data.tiltAngle,
                progress: _controller.value,
                bowCount: _bowCount,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Paints a rainbow that "walks" sideways by drawing successive bows.
///
/// Each bow is a proper upward-arching semicircle (red on top,
/// violet innermost). A bow draws itself, then the next bow
/// starts drawing at the adjacent position while the previous
/// bow erases from its starting foot — repeating until the
/// rainbow walks off-screen.
class _RainbowWalkPainter extends CustomPainter {
  _RainbowWalkPainter({
    required this.origin,
    required this.goesRight,
    required this.tiltAngle,
    required this.progress,
    required this.bowCount,
  });

  final Offset origin;
  final bool goesRight;
  final double tiltAngle;
  final double progress;
  final int bowCount;

  @override
  void paint(Canvas canvas, Size size) {
    final spectrum = RainbowColors.spectrum;
    const bandCount = 6;
    const bandWidth = 5.0;
    const baseRadius = 45.0;

    // The diameter of one bow (distance between its two feet).
    const midRadius = baseRadius + (bandCount - 1) * bandWidth / 2;
    const bowDiameter = 2 * midRadius;

    final dir = goesRight ? 1.0 : -1.0;

    final cycleLength = 1.0 / bowCount;

    // Overall opacity: fade in quickly at the start, fade out at the end.
    final opacity = progress < 0.05
        ? Curves.easeOut.transform(progress / 0.05)
        : progress > 0.90
        ? Curves.easeIn.transform((1.0 - progress) / 0.10)
        : 1.0;
    if (opacity <= 0) return;

    // Apply tilt: rotate the entire walk path around the tap origin.
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(tiltAngle);
    canvas.translate(-origin.dx, -origin.dy);

    for (var i = 0; i < bowCount; i++) {
      // Center of this bow: each successive bow is one diameter apart.
      final center = Offset(origin.dx + i * bowDiameter * dir, origin.dy);

      final drawStart = i * cycleLength;
      final eraseStart = (i + 0.5) * cycleLength;

      final drawT = Curves.easeInOut.transform(
        ((progress - drawStart) / (cycleLength * 0.6)).clamp(0.0, 1.0),
      );
      final eraseT = Curves.easeInOut.transform(
        ((progress - eraseStart) / (cycleLength * 0.6)).clamp(0.0, 1.0),
      );

      if (drawT <= 0) continue; // not started yet
      if (eraseT >= 1.0) continue; // fully erased

      _drawBow(
        canvas,
        center,
        spectrum,
        baseRadius,
        bandWidth,
        bandCount,
        drawProgress: drawT,
        eraseProgress: eraseT,
        opacity: opacity,
      );

      // ── Clouds & sparks at the bow feet ──
      // Clouds appear *before* the rainbow foot touches down and persist
      // until the erase sweeps past that foot, so you never see the arc
      // actually meet the ground.
      final arrivalFoot = goesRight
          ? Offset(center.dx + midRadius, center.dy)
          : Offset(center.dx - midRadius, center.dy);
      final departureFoot = goesRight
          ? Offset(center.dx - midRadius, center.dy)
          : Offset(center.dx + midRadius, center.dy);

      // ── Departure foot (where the arc starts drawing from) ──
      // Sparks burst briefly as the arc lifts off.
      {
        if (drawT > 0.0 && drawT < 0.35) {
          final age = Curves.easeOut.transform(drawT / 0.35);
          _drawFootSparks(
            canvas,
            departureFoot,
            bandWidth * bandCount,
            opacity,
            age,
            i * 2,
          );
        }
      }

      // ── Arrival foot (where the arc finishes drawing to) ──
      // Cloud fades in before the arc lands (drawT ≈ 0.6), stays solid
      // while the foot is on the ground, then fades out as the erase
      // sweeps past (eraseT > 0.8).
      {
        final cloudFadeIn = ((drawT - 0.55) / 0.2).clamp(0.0, 1.0);
        final cloudFadeOut = eraseT < 0.8
            ? 1.0
            : (1.0 - ((eraseT - 0.8) / 0.2).clamp(0.0, 1.0));
        final cloudLife = (cloudFadeIn * cloudFadeOut).clamp(0.0, 1.0);
        if (cloudLife > 0.01) {
          _drawImpactCloud(
            canvas,
            arrivalFoot,
            bandWidth * bandCount,
            opacity * cloudLife,
            0.3,
            i * 2 + 1,
          );
        }
        // Sparks burst as the arc slams down.
        if (drawT > 0.75) {
          final rawAge = ((drawT - 0.75) / 0.25).clamp(0.0, 1.0);
          final completionTime = drawStart + cycleLength * 0.6;
          final postAge = ((progress - completionTime) / (cycleLength * 0.4))
              .clamp(0.0, 1.0);
          final age = drawT < 1.0 ? rawAge * 0.5 : 0.5 + postAge * 0.5;
          if (age < 1.0) {
            _drawFootSparks(
              canvas,
              arrivalFoot,
              bandWidth * bandCount,
              opacity,
              age,
              i * 2 + 1,
            );
          }
        }
      }
    }

    canvas.restore();
  }

  /// Draws one upward-arching bow (semicircular arc with colored bands).
  ///
  /// [drawProgress] 0→1: how much of the arc has been drawn.
  /// [eraseProgress] 0→1: how much has been erased from the start.
  ///
  /// For rightward walking, the bow draws from the left foot to the
  /// right foot, and erases from the left foot. For leftward, it
  /// draws from the right foot to the left foot, and erases from
  /// the right foot.
  void _drawBow(
    Canvas canvas,
    Offset center,
    List<Color> spectrum,
    double baseRadius,
    double bandWidth,
    int bandCount, {
    required double drawProgress,
    required double eraseProgress,
    required double opacity,
  }) {
    if (drawProgress <= 0 || eraseProgress >= 1.0) return;

    // We parameterize the top semicircle as p ∈ [0, 1]:
    //   p = 0 → left foot, p = 0.5 → apex (top), p = 1 → right foot.
    //
    // In Flutter's coordinate system (y-down):
    //   left foot = angle π, apex = angle 3π/2 (= -π/2), right foot = angle 2π (= 0).
    //   So the arc goes from π to 2π (positive sweep of π) = upward arch.
    double pStart; // visible start (after erase)
    double pEnd; // visible end (drawn so far)

    if (goesRight) {
      // Draws left→right, erases left→right.
      pStart = eraseProgress;
      pEnd = drawProgress;
    } else {
      // Draws right→left, erases right→left.
      pStart = 1.0 - drawProgress;
      pEnd = 1.0 - eraseProgress;
    }

    if (pEnd <= pStart + 0.005) return;

    // Map p to angle: p=0 → π, p=1 → 2π.
    // startAngle = π + pStart * π, sweepAngle = (pEnd - pStart) * π.
    final startAngle = math.pi + pStart * math.pi;
    final sweepAngle = (pEnd - pStart) * math.pi;

    for (var i = 0; i < bandCount; i++) {
      // Red (i=0) outermost = largest radius, violet innermost.
      final radius = baseRadius + (bandCount - 1 - i) * bandWidth;
      final color = spectrum[i].withValues(alpha: opacity * 0.75);

      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = bandWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        paint,
      );
    }

    // Soft glow behind the visible arc.
    if (opacity > 0.3) {
      final glowRadius = baseRadius + bandCount * bandWidth;
      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: opacity * 0.08),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const [0.2, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: glowRadius));
      canvas.drawCircle(center, glowRadius, glowPaint);
    }
  }

  /// Draws a cumulus-style impact cloud centered on the bow foot.
  ///
  /// Built from overlapping solid circles (like a cartoon cloud) that
  /// pop in and drift upward, then fade out. Sized to cover the rainbow
  /// band width at the foot.
  void _drawImpactCloud(
    Canvas canvas,
    Offset foot,
    double footWidth,
    double opacity,
    double age,
    int seed,
  ) {
    if (age <= 0) return;

    // Cloud lifecycle: pop in, linger, fade out.
    final cloudOpacity =
        opacity *
        (age < 0.12
            ? Curves.easeOut.transform(age / 0.12)
            : Curves.easeIn.transform((1.0 - age).clamp(0.0, 1.0)) * 0.85);
    if (cloudOpacity <= 0.01) return;

    final rng = math.Random(seed * 53 + 3);

    final scale = 1.0 + age * 0.4; // cloud billows outward
    final drift = -age * 6.0; // cloud drifts upward slightly
    final cloudW = footWidth * 1.2; // half-width of the cloud footprint

    // ── Predefined puff layout for a cumulus silhouette ──
    // Each puff: (dx fraction, dy fraction, radius fraction).
    // dx/dy are relative to cloudW, radius is relative to cloudW.
    const puffs = [
      // Bottom row — flat base.
      (-0.35, 0.15, 0.38),
      (0.0, 0.18, 0.42),
      (0.35, 0.15, 0.36),
      // Middle row — the bulk.
      (-0.25, -0.08, 0.44),
      (0.12, -0.05, 0.48),
      (0.38, -0.02, 0.36),
      (-0.45, 0.02, 0.32),
      // Top bumps — the signature cumulus humps.
      (-0.15, -0.30, 0.40),
      (0.20, -0.35, 0.36),
      (-0.40, -0.18, 0.30),
      (0.42, -0.15, 0.28),
      // Apex puff.
      (0.02, -0.45, 0.32),
    ];

    // Light grey shadow pass (drawn first, slightly offset down-right).
    for (final (dx, dy, r) in puffs) {
      final jx = dx + (rng.nextDouble() - 0.5) * 0.06;
      final jy = dy + (rng.nextDouble() - 0.5) * 0.04;
      final radius = r * cloudW * scale;
      final center = Offset(
        foot.dx + jx * cloudW * scale + 1.5,
        foot.dy + jy * cloudW * scale + drift + 2.0,
      );
      final shadowPaint = Paint()
        ..color = const Color(0xFF9E9E9E).withValues(alpha: cloudOpacity * 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);
      canvas.drawCircle(center, radius, shadowPaint);
    }

    // Main white cloud pass.
    for (final (dx, dy, r) in puffs) {
      final jx = dx + (rng.nextDouble() - 0.5) * 0.06;
      final jy = dy + (rng.nextDouble() - 0.5) * 0.04;
      final radius = r * cloudW * scale;
      final center = Offset(
        foot.dx + jx * cloudW * scale,
        foot.dy + jy * cloudW * scale + drift,
      );

      // Slightly varying white tones for depth.
      final lum = 0.94 + rng.nextDouble() * 0.06; // 0.94–1.0
      final cloudColor = HSLColor.fromAHSL(cloudOpacity, 0, 0, lum).toColor();

      final paint = Paint()
        ..color = cloudColor
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
      canvas.drawCircle(center, radius, paint);
    }

    // Bright highlight on the top-center puffs.
    for (final (dx, dy, r) in puffs) {
      if (dy > -0.15) continue; // only top puffs
      final jx = dx + (rng.nextDouble() - 0.5) * 0.06;
      final jy = dy + (rng.nextDouble() - 0.5) * 0.04;
      final radius = r * cloudW * scale * 0.55;
      final center = Offset(
        foot.dx + jx * cloudW * scale - 1.0,
        foot.dy + jy * cloudW * scale + drift - radius * 0.3,
      );
      final highlightPaint = Paint()
        ..color = Colors.white.withValues(alpha: cloudOpacity * 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
      canvas.drawCircle(center, radius, highlightPaint);
    }
  }

  /// Draws impact sparks shooting upward from where the bow meets the ground.
  ///
  /// [foot] is the ground-level point of the bow's endpoint.
  /// [footWidth] is the rainbow band thickness at the foot, used for scaling.
  /// [age] 0→1 controls the spark lifecycle (burst → fade).
  void _drawFootSparks(
    Canvas canvas,
    Offset foot,
    double footWidth,
    double opacity,
    double age,
    int seed,
  ) {
    if (age <= 0) return;

    const sparkCount = 24;
    // Keep sparks at full brightness longer — only fade near the very end.
    final sparkOpacity =
        opacity *
        (age < 0.15
            ? Curves.easeOut.transform(age / 0.15)
            : age < 0.7
            ? 1.0
            : (1.0 - Curves.easeIn.transform((age - 0.7) / 0.3)));
    if (sparkOpacity <= 0.01) return;

    // Scale spark spread to cover the rainbow foot area.
    final spreadRadius = footWidth * 1.1;

    // Deterministic seed per foot so sparks stay stable across frames.
    final rng = math.Random(seed * 37 + 13);

    for (var s = 0; s < sparkCount; s++) {
      // Mostly upward (−π/2) with ±80° sideways scatter — wide fan.
      final spreadAngle =
          -math.pi / 2 + (rng.nextDouble() - 0.5) * math.pi * 0.89;
      // Horizontal jitter within the foot width so sparks span the landing.
      final xJitter = (rng.nextDouble() - 0.5) * footWidth * 0.7;
      final maxDist = spreadRadius * (0.5 + rng.nextDouble() * 0.8);
      final dist = maxDist * Curves.easeOut.transform(age);

      // Gravity: sparks arc upward then fall back toward the ground.
      final gravity = age * age * 22.0;

      final sparkPos = Offset(
        foot.dx + xJitter + math.cos(spreadAngle) * dist,
        foot.dy + math.sin(spreadAngle) * dist + gravity,
      );

      // Alternate pink / gold / white for a rainbow-impact feel.
      final hueChoice = rng.nextDouble();
      final double hue;
      final double sat;
      final double lit;
      if (hueChoice < 0.35) {
        // Pink / magenta — bright.
        hue = 330 + rng.nextDouble() * 30;
        sat = 0.9 + rng.nextDouble() * 0.1;
        lit = 0.7 + rng.nextDouble() * 0.2;
      } else if (hueChoice < 0.65) {
        // Gold / yellow — vivid.
        hue = 40 + rng.nextDouble() * 20;
        sat = 0.95 + rng.nextDouble() * 0.05;
        lit = 0.65 + rng.nextDouble() * 0.2;
      } else {
        // Bright white-hot spark.
        hue = rng.nextDouble() * 360;
        sat = 0.0 + rng.nextDouble() * 0.08;
        lit = 0.92 + rng.nextDouble() * 0.08;
      }

      final sparkColor = HSLColor.fromAHSL(
        sparkOpacity,
        hue,
        sat,
        lit,
      ).toColor();

      final baseSize = (3.0 + rng.nextDouble() * 3.0) * (1.0 - age * 0.25);

      // Draw a 4-point star (two thin crossed lines) with glow.
      final armLength = baseSize * 2.5;
      // Soft glow behind the star.
      canvas.drawCircle(
        sparkPos,
        armLength * 0.8,
        Paint()
          ..color = sparkColor.withValues(alpha: sparkOpacity * 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
      );
      final starPaint = Paint()
        ..color = sparkColor
        ..strokeWidth = baseSize * 0.5
        ..strokeCap = StrokeCap.round;
      // Vertical arm.
      canvas.drawLine(
        sparkPos.translate(0, -armLength),
        sparkPos.translate(0, armLength),
        starPaint,
      );
      // Horizontal arm.
      canvas.drawLine(
        sparkPos.translate(-armLength, 0),
        sparkPos.translate(armLength, 0),
        starPaint,
      );
      // Bright white center dot.
      canvas.drawCircle(
        sparkPos,
        baseSize * 0.6,
        Paint()..color = Colors.white.withValues(alpha: sparkOpacity),
      );
    }
  }

  @override
  bool shouldRepaint(_RainbowWalkPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      origin != oldDelegate.origin ||
      goesRight != oldDelegate.goesRight ||
      tiltAngle != oldDelegate.tiltAngle ||
      bowCount != oldDelegate.bowCount;
}

/// Paints an animated rainbow bar that scrolls horizontally.
class _RainbowBarPainter extends CustomPainter {
  _RainbowBarPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    // Create a rainbow gradient that shifts with progress.
    final colors = <Color>[];
    final stops = <double>[];
    final spectrum = RainbowColors.spectrum;
    final count = spectrum.length;

    for (var i = 0; i <= count; i++) {
      final color = spectrum[i % count].withValues(alpha: 0.8);
      colors.add(color);
      stops.add(i / count);
    }

    final shiftedRect = Rect.fromLTWH(
      -size.width * progress,
      0,
      size.width * 2,
      size.height,
    );

    final paint = Paint()
      ..shader = LinearGradient(
        colors: [...colors, ...colors],
        stops: [
          for (var i = 0; i < stops.length; i++) stops[i] * 0.5,
          for (var i = 0; i < stops.length; i++) 0.5 + stops[i] * 0.5,
        ],
      ).createShader(shiftedRect);

    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
  }

  @override
  bool shouldRepaint(_RainbowBarPainter oldDelegate) =>
      progress != oldDelegate.progress;
}
