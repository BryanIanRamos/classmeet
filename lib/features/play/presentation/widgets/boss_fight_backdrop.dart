import 'package:flutter/widgets.dart';
import 'package:rive/rive.dart';

import '../../../../core/theme/app_colors.dart';
import '../../application/boss_fight_adventure.dart';

/// The animated scene behind a fight: an artboard of the Boss Fight Rive
/// file, one for each enemy and one for the 1v1.
///
/// Each artboard is 800 × 440 with its ground at [groundAt], the same share
/// as the arena's ground, so the fighters stand on its grass, stone or
/// boards. Its default state machine loops an `Idle` timeline.
enum BossFightBackdrop {
  /// Fib Bot: a sunny meadow, clouds drifting.
  meadow('Backdrop Meadow'),

  /// Muddle Imp: a misty marsh at dusk, fireflies.
  marsh('Backdrop Marsh'),

  /// Blank Golem: a rocky quarry, dust and a gliding bird.
  quarry('Backdrop Quarry'),

  /// Exam Warden, the boss: a night hall, a clock tower and torches.
  hall('Backdrop Hall'),

  /// Quiz Battle 1v1: a quiz-show stage, spotlights and a crowd.
  stage('Backdrop Stage');

  const BossFightBackdrop(this.artboard);

  final String artboard;

  /// Where the ground starts, as a share of the artboard from the top.
  static const groundAt = 0.72;

  /// The scene for a fight with [enemy], or the stage for a 1v1 (null).
  static BossFightBackdrop of(BossFightEnemy? enemy) => switch (enemy) {
    null => stage,
    BossFightEnemy.fibSprite => meadow,
    BossFightEnemy.muddleImp => marsh,
    BossFightEnemy.blankGolem => quarry,
    BossFightEnemy.examWarden => hall,
  };

  /// How the scene lights the fighters standing in it.
  BossFightLight get light => switch (this) {
    meadow => BossFightLight.daylight,
    // Dusk under the moon, high on the right.
    marsh => const BossFightLight(
      tint: AppColors.sky900,
      strength: 0.3,
      glow: AppColors.sky100,
      glowAlpha: 0.18,
      glowFrom: BossFightGlowFrom.right,
      shadow: 0.42,
    ),
    // A low sun on the left.
    quarry => const BossFightLight(
      tint: AppColors.talon300,
      strength: 0.24,
      glow: AppColors.ember300,
      glowAlpha: 0.16,
      glowFrom: BossFightGlowFrom.left,
      shadow: 0.34,
    ),
    // Night, and the torches between the fighters.
    hall => const BossFightLight(
      tint: AppColors.sky900,
      strength: 0.34,
      glow: AppColors.ember300,
      glowAlpha: 0.22,
      glowFrom: BossFightGlowFrom.inner,
      shadow: 0.5,
    ),
    // Warm spotlights from above.
    stage => const BossFightLight(
      tint: AppColors.talon100,
      strength: 0.15,
      glow: AppColors.talon50,
      glowAlpha: 0.16,
      shadow: 0.38,
    ),
  };
}

/// Where a scene's light comes from, for the glow on the fighters;
/// [inner] is the side facing the other fighter.
enum BossFightGlowFrom { top, left, right, inner }

/// How a scene lights the fighters in it, so they stand in its light and
/// not in the daylight they are drawn in: a [tint] they take on (multiplied
/// in at [strength]: night darkens and cools them, a sunset warms them), a
/// [glow] on the side its light comes from, and a [shadow] at their feet.
///
/// Only the arena lights them: the same characters stay as drawn on the
/// cards, the map and in Summit Climb.
final class BossFightLight {
  const BossFightLight({
    this.tint,
    this.strength = 0,
    this.glow,
    this.glowAlpha = 0,
    this.glowFrom = BossFightGlowFrom.top,
    required this.shadow,
  });

  /// The meadow's light: the fighters as drawn, with their shadows.
  static const daylight = BossFightLight(shadow: 0.3);

  final Color? tint;

  /// How much of [tint] is multiplied in, from 0 (none) to 1.
  final double strength;

  final Color? glow;

  /// The glow's alpha on its lit edge; it fades out across the fighter.
  final double glowAlpha;

  final BossFightGlowFrom glowFrom;

  /// The alpha of the shadow at the feet, at its middle.
  final double shadow;

  /// Where the glow fades out, as a share of the way across.
  static const glowReach = 0.65;

  /// The [tint] as a filter, or null in daylight.
  ColorFilter? get filter {
    final tint = this.tint;
    if (tint == null || strength == 0) return null;
    double channel(double c) => 1 - strength + strength * c;
    return ColorFilter.matrix([
      channel(tint.r), 0, 0, 0, 0, //
      0, channel(tint.g), 0, 0, 0, //
      0, 0, channel(tint.b), 0, 0, //
      0, 0, 0, 1, 0,
    ]);
  }

  /// The lit edge of a fighter standing on the left ([onLeft]) or right.
  Alignment glowStart({required bool onLeft}) => switch (glowFrom) {
    BossFightGlowFrom.top => Alignment.topCenter,
    BossFightGlowFrom.left => Alignment.centerLeft,
    BossFightGlowFrom.right => Alignment.centerRight,
    BossFightGlowFrom.inner =>
      onLeft ? Alignment.centerRight : Alignment.centerLeft,
  };
}

/// A fighter in [light]: tinted, and glowing on the side the light comes
/// from. [onLeft] is the user's side.
class BossFightLit extends StatelessWidget {
  const BossFightLit({
    super.key,
    required this.light,
    required this.onLeft,
    required this.child,
  });

  final BossFightLight light;
  final bool onLeft;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    var lit = child;
    if (light.filter case final filter?) {
      lit = ColorFiltered(colorFilter: filter, child: lit);
    }
    final glow = light.glow;
    if (glow != null && light.glowAlpha > 0) {
      final start = light.glowStart(onLeft: onLeft);
      lit = ShaderMask(
        // Only over the fighter's own pixels.
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => LinearGradient(
          begin: start,
          end: -start,
          colors: [
            glow.withValues(alpha: light.glowAlpha),
            glow.withValues(alpha: 0),
          ],
          stops: const [0, BossFightLight.glowReach],
        ).createShader(bounds),
        child: lit,
      );
    }
    return lit;
  }
}

/// A soft oval shadow where a fighter stands, darkest at its middle.
class BossFightFootShadow extends StatelessWidget {
  const BossFightFootShadow({super.key, required this.alpha});

  final double alpha;

  /// Its width, as a share of the fighter's square, and its height as a
  /// share of its width.
  static const widthShare = 0.56;
  static const heightShare = 0.22;

  @override
  Widget build(BuildContext context) =>
      IgnorePointer(child: CustomPaint(painter: _FootShadowPainter(alpha)));
}

class _FootShadowPainter extends CustomPainter {
  const _FootShadowPainter(this.alpha);

  final double alpha;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2;
    final center = Offset(radius, radius);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.black.withValues(alpha: alpha),
          AppColors.black.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas
      ..save()
      // A circle squashed into the oval.
      ..scale(1, size.height / size.width)
      ..drawCircle(center, radius, paint)
      ..restore();
  }

  @override
  bool shouldRepaint(_FootShadowPainter old) => old.alpha != alpha;
}

/// Draws [backdrop] from [file], covering the arena with its ground at the
/// bottom. A file without that artboard (an older export) draws [fallback]
/// instead.
///
/// With [animate] off (reduced motion) the scene stands still.
class BossFightBackdropArt extends StatefulWidget {
  const BossFightBackdropArt({
    super.key,
    required this.file,
    required this.backdrop,
    required this.fallback,
    this.animate = true,
  });

  final File file;
  final BossFightBackdrop backdrop;
  final Widget fallback;
  final bool animate;

  @override
  State<BossFightBackdropArt> createState() => _BossFightBackdropArtState();
}

class _BossFightBackdropArtState extends State<BossFightBackdropArt> {
  RiveWidgetController? _controller;

  @override
  void initState() {
    super.initState();
    _controller = _create();
  }

  RiveWidgetController? _create() {
    final name = widget.backdrop.artboard;
    final probe = widget.file.artboard(name);
    if (probe == null) return null;
    probe.dispose();
    return RiveWidgetController(
      widget.file,
      artboardSelector: ArtboardSelector.byName(name),
    )..active = widget.animate;
  }

  @override
  void didUpdateWidget(BossFightBackdropArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.file != oldWidget.file ||
        widget.backdrop != oldWidget.backdrop) {
      final old = _controller;
      _controller = _create();
      // The old one is still on screen until this frame is built.
      WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
      return;
    }
    if (widget.animate != oldWidget.animate) {
      _controller?.active = widget.animate;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return widget.fallback;
    return IgnorePointer(
      child: RepaintBoundary(
        child: RiveWidget(
          controller: controller,
          fit: Fit.cover,
          alignment: Alignment.bottomCenter,
        ),
      ),
    );
  }
}
