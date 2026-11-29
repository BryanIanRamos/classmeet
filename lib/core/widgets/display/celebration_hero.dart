import 'package:flutter/material.dart';

import '../../assets/app_images.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_gradients.dart';
import '../../theme/app_semantic_colors.dart';
import 'app_illustration.dart';

/// The celebration art at the top of "Quiz setup complete!" (frame 118) and
/// the quiz results (frame 132): a Talon-300 glow rising behind two Plume-50
/// clouds, a fade to Plume-50, and Ollie ([owl]) in front.
///
/// Geometry from the frames' "Frame 1183" (426 wide, clipped): the art keeps
/// its size and stays centred, so a narrow screen crops its sides and a wide
/// one shows more of the clouds. The page under it is Plume-50 and starts at
/// [height], where the design lays it over the art.
///
/// [overlay] is drawn over the clouds and under Ollie, at the art's origin
/// and width (the confetti of 132). The glow is a blurred ellipse in Figma
/// (layer blur 126.6), drawn here as a radial gradient with its falloff.
/// Decorative: hidden from screen readers.
class CelebrationHero extends StatelessWidget {
  const CelebrationHero({
    super.key,
    required this.owl,
    required this.owlOffset,
    this.height = defaultHeight,
    this.overlay,
  });

  /// Ollie's picture and its top left corner in the art.
  final AppImage owl;
  final Offset owlOffset;

  /// How much of the art shows (118: 235 of 308).
  final double height;

  final Widget? overlay;

  /// Width of the art.
  static const artWidth = 426.0;

  static const defaultHeight = 235.0;

  /// The centre of the glow.
  static const _glowCenter = Offset(219.5, 404.5);

  /// The glow's strength by distance from its centre, sampled on the frame's
  /// render (an ellipse of radius 311.5 blurred by Figma's 126.6).
  static const _glowFalloff = [
    (230.0, 0.90),
    (270.0, 0.73),
    (300.0, 0.547),
    (329.0, 0.344),
    (356.0, 0.188),
    (380.0, 0.086),
    (404.0, 0.027),
    (_glowReach, 0.0),
  ];

  /// Where the glow ends.
  static const _glowReach = 438.0;

  /// Top left corners of the clouds (measured on the frame's render).
  static const _leftCloud = Offset(-86, 79);
  static const _rightCloud = Offset(259.5, 101);

  /// Top and height of the fade to Plume-50 (the gradient's last stop is at
  /// 0.284 of the 176 high rectangle; Plume-50 below it).
  static const _fadeTop = 132.0;
  static const _fadeHeight = 50.0;

  static final Gradient _glow = RadialGradient(
    colors: [
      for (final (_, strength) in _glowFalloff)
        AppColors.talon300.withValues(alpha: strength),
    ],
    stops: [for (final (distance, _) in _glowFalloff) distance / _glowReach],
  );

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ClipRect(
        child: SizedBox(
          height: height,
          child: ColoredBox(
            color: context.colors.surfaceWhite,
            child: LayoutBuilder(
              builder: (context, box) {
                final left = (box.maxWidth - artWidth) / 2;
                Widget at(Offset offset, Widget child) => Positioned(
                  left: left + offset.dx,
                  top: offset.dy,
                  child: child,
                );
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    at(
                      _glowCenter - const Offset(_glowReach, _glowReach),
                      SizedBox.square(
                        dimension: _glowReach * 2,
                        child: DecoratedBox(
                          decoration: BoxDecoration(gradient: _glow),
                        ),
                      ),
                    ),
                    at(
                      _leftCloud,
                      const AppIllustration(AppImages.createCelebrateCloudLeft),
                    ),
                    at(
                      _rightCloud,
                      const AppIllustration(
                        AppImages.createCelebrateCloudRight,
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: _fadeTop,
                      height: _fadeHeight,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: AppGradients.fade(AppColors.plume50),
                        ),
                      ),
                    ),
                    const Positioned(
                      left: 0,
                      right: 0,
                      top: _fadeTop + _fadeHeight,
                      bottom: 0,
                      child: ColoredBox(color: AppColors.plume50),
                    ),
                    if (overlay case final overlay?)
                      at(
                        Offset.zero,
                        SizedBox(
                          width: artWidth,
                          height: height,
                          child: overlay,
                        ),
                      ),
                    at(owlOffset, AppIllustration(owl)),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
