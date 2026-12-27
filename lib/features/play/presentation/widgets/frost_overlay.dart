import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';

/// Ice over the whole screen while a Freeze holds the user's answer (1v1,
/// D-47 follow-up): frost creeps in from the edges and corners, ice ferns
/// grow inward from them, and a few snowflakes drift down. When the answer
/// unlocks it melts away. It never takes a tap.
///
/// With reduced motion the frost comes and goes at once and the flakes
/// stand still.
class FrostOverlay extends StatefulWidget {
  const FrostOverlay({super.key, required this.frozen});

  final bool frozen;

  /// How long the frost takes to creep in, and to melt.
  static const creepTime = Duration(milliseconds: 700);
  static const meltTime = Duration(milliseconds: 500);

  /// One fall of the snowflakes, top to bottom.
  static const fallTime = Duration(seconds: 6);

  @override
  State<FrostOverlay> createState() => _FrostOverlayState();
}

class _FrostOverlayState extends State<FrostOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _frost = AnimationController(
    vsync: this,
    duration: FrostOverlay.creepTime,
    reverseDuration: FrostOverlay.meltTime,
    value: widget.frozen ? 1 : 0,
  );
  late final AnimationController _fall = AnimationController(
    vsync: this,
    duration: FrostOverlay.fallTime,
  );

  bool get _still =>
      AppMotion.of(context, FrostOverlay.creepTime) == Duration.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(FrostOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.frozen != oldWidget.frozen) _sync();
  }

  void _sync() {
    if (_still) {
      _frost.value = widget.frozen ? 1 : 0;
      _fall.stop();
      return;
    }
    if (widget.frozen) {
      _frost.forward();
      if (!_fall.isAnimating) _fall.repeat();
    } else {
      _frost.reverse().whenCompleteOrCancel(() {
        if (mounted && !widget.frozen) _fall.stop();
      });
    }
  }

  @override
  void dispose() {
    _frost.dispose();
    _fall.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: Listenable.merge([_frost, _fall]),
          builder: (context, _) {
            if (_frost.value == 0) return const SizedBox.expand();
            return RepaintBoundary(
              child: CustomPaint(
                size: Size.infinite,
                painter: FrostPainter(
                  amount: Curves.easeOut.transform(_frost.value),
                  fall: _fall.value,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Paints the frost: [amount] from none (0) to full (1), the snowflakes
/// [fall] of the way through their loop. The same pattern every time.
class FrostPainter extends CustomPainter {
  const FrostPainter({required this.amount, required this.fall});

  final double amount;
  final double fall;

  /// How deep the frost reaches from each edge, and from each corner, as a
  /// share of the screen's shorter side.
  static const edgeShare = 0.16;
  static const cornerShare = 0.46;

  /// Ice ferns along the edges, and how far in they grow.
  static const ferns = 34;
  static const fernShare = 0.11;

  static const flakes = 16;

  /// A snowflake's arm, in logical pixels.
  static const flakeMin = 5.0;
  static const flakeMax = 11.0;

  static const _seed = 2718;

  @override
  void paint(Canvas canvas, Size size) {
    if (amount <= 0) return;
    final rect = Offset.zero & size;
    final side = size.shortestSide;
    _tint(canvas, rect);
    _edges(canvas, rect, side);
    _corners(canvas, rect, side);
    _ferns(canvas, rect, side);
    _flakes(canvas, size);
  }

  /// A faint cold wash over everything.
  void _tint(Canvas canvas, Rect rect) {
    canvas.drawRect(
      rect,
      Paint()..color = AppColors.sky100.withValues(alpha: 0.3 * amount),
    );
  }

  /// Frost along each edge, white at the edge, gone inward.
  void _edges(Canvas canvas, Rect rect, double side) {
    final depth = side * edgeShare * amount;
    final colors = [
      AppColors.sky300.withValues(alpha: 0.8 * amount),
      AppColors.sky100.withValues(alpha: 0.6 * amount),
      AppColors.sky100.withValues(alpha: 0),
    ];
    const stops = [0.0, 0.45, 1.0];
    void band(Rect band, Alignment from, Alignment to) => canvas.drawRect(
      band,
      Paint()
        ..shader = LinearGradient(
          begin: from,
          end: to,
          colors: colors,
          stops: stops,
        ).createShader(band),
    );
    band(
      Rect.fromLTWH(rect.left, rect.top, rect.width, depth),
      Alignment.topCenter,
      Alignment.bottomCenter,
    );
    band(
      Rect.fromLTWH(rect.left, rect.bottom - depth, rect.width, depth),
      Alignment.bottomCenter,
      Alignment.topCenter,
    );
    band(
      Rect.fromLTWH(rect.left, rect.top, depth, rect.height),
      Alignment.centerLeft,
      Alignment.centerRight,
    );
    band(
      Rect.fromLTWH(rect.right - depth, rect.top, depth, rect.height),
      Alignment.centerRight,
      Alignment.centerLeft,
    );
  }

  /// Thicker frost in the corners.
  void _corners(Canvas canvas, Rect rect, double side) {
    final radius = side * cornerShare * amount;
    for (final corner in [
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ]) {
      final circle = Rect.fromCircle(center: corner, radius: radius);
      canvas.drawCircle(
        corner,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppColors.sky300.withValues(alpha: 0.85 * amount),
              AppColors.sky100.withValues(alpha: 0.55 * amount),
              AppColors.sky100.withValues(alpha: 0),
            ],
            stops: const [0, 0.4, 1],
          ).createShader(circle),
      );
    }
  }

  /// Ice ferns: a stem from the edge inward, with pairs of short branches.
  void _ferns(Canvas canvas, Rect rect, double side) {
    final random = Random(_seed);
    final paint = Paint()
      ..color = AppColors.onFill.withValues(alpha: 0.95 * amount)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final shade = Paint()
      ..color = AppColors.sky500.withValues(alpha: 0.6 * amount)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final perimeter = 2 * (rect.width + rect.height);
    for (var i = 0; i < ferns; i++) {
      // Where on the edge it starts, and which way is inward.
      var at = (i + random.nextDouble() * 0.8) / ferns * perimeter;
      final Offset start;
      final double inward;
      if (at < rect.width) {
        start = Offset(at, rect.top);
        inward = pi / 2;
      } else if ((at -= rect.width) < rect.height) {
        start = Offset(rect.right, at);
        inward = pi;
      } else if ((at -= rect.height) < rect.width) {
        start = Offset(rect.right - at, rect.bottom);
        inward = -pi / 2;
      } else {
        at -= rect.width;
        start = Offset(rect.left, rect.bottom - at);
        inward = 0;
      }
      final angle = inward + (random.nextDouble() - 0.5) * 0.9;
      final length = side * fernShare * (0.5 + random.nextDouble()) * amount;
      _fern(canvas, start, angle, length, paint, shade, random);
    }
  }

  void _fern(
    Canvas canvas,
    Offset start,
    double angle,
    double length,
    Paint paint,
    Paint shade,
    Random random,
  ) {
    Offset along(Offset from, double a, double d) =>
        from + Offset(cos(a) * d, sin(a) * d);
    final end = along(start, angle, length);
    canvas
      ..drawLine(start + const Offset(1, 1), end + const Offset(1, 1), shade)
      ..drawLine(start, end, paint);
    const branches = 4;
    for (var b = 1; b <= branches; b++) {
      final at = along(start, angle, length * b / (branches + 1));
      final reach = length * 0.38 * (1 - b / (branches + 2));
      final spread = 0.7 + random.nextDouble() * 0.25;
      canvas
        ..drawLine(at, along(at, angle + spread, reach), paint)
        ..drawLine(at, along(at, angle - spread, reach), paint);
    }
  }

  /// Six-armed snowflakes drifting down and sideways.
  void _flakes(Canvas canvas, Size size) {
    final random = Random(_seed + 1);
    final paint = Paint()
      ..color = AppColors.onFill.withValues(alpha: 0.95 * amount)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final shade = Paint()
      ..color = AppColors.sky700.withValues(alpha: 0.6 * amount)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < flakes; i++) {
      final x0 = random.nextDouble();
      final phase = random.nextDouble();
      final arm = flakeMin + random.nextDouble() * (flakeMax - flakeMin);
      final sway = random.nextDouble() * 2 * pi;
      final t = (phase + fall) % 1;
      final center = Offset(
        (x0 + sin(t * 2 * pi + sway) * 0.03) * size.width,
        (t * 1.1 - 0.05) * size.height,
      );
      final turn = t * pi + sway;
      for (var a = 0; a < 6; a++) {
        final angle = turn + a * pi / 3;
        final tip = center + Offset(cos(angle), sin(angle)) * arm;
        canvas
          ..drawLine(
            center + const Offset(0.8, 0.8),
            tip + const Offset(0.8, 0.8),
            shade,
          )
          ..drawLine(center, tip, paint);
      }
    }
  }

  @override
  bool shouldRepaint(FrostPainter old) =>
      old.amount != amount || old.fall != fall;
}
