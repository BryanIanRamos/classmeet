import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';

/// The round Play / Pause button of Listen mode (frame 89, "Frame 1249"): a
/// 53 Sage-500 circle with a white glyph, a rounded triangle while paused and
/// two rounded bars while playing.
///
/// The design only shows the paused state; the pause glyph is an assumption
/// (two bars about as big as the triangle, same rounding). Lucide's play and
/// pause are outlines, so both glyphs are drawn here, filled.
///
/// States follow the filled [AppButton](package:classmeet/core/widgets/buttons/app_button.dart)
/// pattern: Sage-700 hovered, Sage-900 pressed. A null [onPressed] disables
/// it (Grey-200).
class ListenPlayButton extends StatelessWidget {
  const ListenPlayButton({
    super.key,
    required this.playing,
    required this.onPressed,
  });

  /// Playing: shows Pause. Paused: shows Play.
  final bool playing;

  final VoidCallback? onPressed;

  /// Diameter of the button (spec 89: 53).
  static const size = 53.0;

  /// Box of the glyph, 12 in from the button's edge (spec 89 "Polygon 1": 29).
  static const glyphSize = 29.0;

  /// Corner radius of the glyph (spec 89: 2).
  static const glyphRadius = 2.0;

  /// A pause bar's width, the gap between the two, and their height: the bars
  /// are as high as the triangle is.
  static const pauseBarWidth = 6.0;
  static const pauseBarGap = 6.0;
  static const pauseBarHeight = 22.0;

  Color _background(Set<WidgetState> states) {
    if (states.contains(WidgetState.disabled)) return AppColors.grey200;
    if (states.contains(WidgetState.pressed)) return AppColors.sage900;
    if (states.contains(WidgetState.hovered)) return AppColors.sage700;
    return AppColors.sage500;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return TextButton(
      onPressed: onPressed,
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(_background),
        shape: const WidgetStatePropertyAll(CircleBorder()),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        fixedSize: const WidgetStatePropertyAll(Size.square(size)),
        minimumSize: const WidgetStatePropertyAll(Size.square(size)),
        maximumSize: const WidgetStatePropertyAll(Size.square(size)),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        splashFactory: NoSplash.splashFactory,
        elevation: const WidgetStatePropertyAll(0),
        shadowColor: const WidgetStatePropertyAll(Colors.transparent),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
      ),
      child: Semantics(
        label: playing ? 'Pause' : 'Play',
        excludeSemantics: true,
        child: SizedBox.square(
          dimension: glyphSize,
          child: CustomPaint(
            painter: ListenGlyphPainter(
              playing: playing,
              color: colors.iconWhite,
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws the Play triangle or the Pause bars filling a square box, centred.
class ListenGlyphPainter extends CustomPainter {
  const ListenGlyphPainter({required this.playing, required this.color});

  final bool playing;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final fill = Paint()..color = color;
    if (playing) {
      const width = ListenPlayButton.pauseBarWidth;
      const gap = ListenPlayButton.pauseBarGap;
      const height = ListenPlayButton.pauseBarHeight;
      const radius = Radius.circular(ListenPlayButton.glyphRadius);
      for (final side in const [-1, 1]) {
        final left = center.dx + (side < 0 ? -gap / 2 - width : gap / 2);
        canvas.drawRRect(
          RRect.fromLTRBR(
            left,
            center.dy - height / 2,
            left + width,
            center.dy + height / 2,
            radius,
          ),
          fill,
        );
      }
      return;
    }
    // Figma's triangle has its corners on the circle in the box and corners
    // rounded by [glyphRadius]. A triangle whose corners lie that much
    // further in, drawn with a round-joined stroke twice as wide as the
    // radius, has exactly that outline.
    const rounding = ListenPlayButton.glyphRadius;
    final reach = size.width / 2 - 2 * rounding;
    final path = Path();
    for (var i = 0; i < 3; i++) {
      final angle = i * 2 * math.pi / 3;
      final corner = center + Offset(math.cos(angle), math.sin(angle)) * reach;
      if (i == 0) {
        path.moveTo(corner.dx, corner.dy);
      } else {
        path.lineTo(corner.dx, corner.dy);
      }
    }
    path.close();
    canvas
      ..drawPath(path, fill)
      ..drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 * rounding
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(ListenGlyphPainter oldDelegate) =>
      oldDelegate.playing != playing || oldDelegate.color != color;
}
