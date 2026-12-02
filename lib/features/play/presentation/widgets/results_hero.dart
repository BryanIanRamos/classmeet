import 'package:flutter/material.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/widgets/display/app_illustration.dart';
import '../../../../core/widgets/display/celebration_hero.dart';

/// The celebration art at the top of the results (frame 132, "Frame 1183"):
/// the shared [CelebrationHero] (the Talon glow, the clouds and a fade) with
/// the confetti over the clouds and the cheering Ollie in front.
///
/// The art is 231 tall here: the page starts there, over the 308 of the art
/// (spec: the art from 63, "Frame 1149" at 294). Ollie stands at (122.5, 71)
/// in it and the confetti, 768 wide, starts at (-177, -47), cut by the frame.
///
/// The page under the art is Sprout-50 in this frame, where [CelebrationHero]
/// is built for 118's Plume-50: its clouds are Plume-50 art, and its fade and
/// page colour Plume-50. Until it takes the page colour as a parameter
/// (INC-36), this widget lays what the design has over the hero's own, in the
/// order of the design: the clouds again in Sprout-50 (the same art, recoloured
/// from Plume-50 and with the same two offsets as [CelebrationHero]'s), the
/// fade to Sprout-50 (spec "Rectangle 26": 176 tall from y 132, the tint
/// complete at 0.2837 of it) and the confetti.
class ResultsHero extends StatelessWidget {
  const ResultsHero({super.key});

  /// How much of the art shows.
  static const height = 231.0;

  /// Where Ollie's picture starts in the art (spec "Group 63": x 123.5 and y
  /// 134 in a frame at 1 and 63).
  static const owlOffset = Offset(122.5, 71);

  /// Where the confetti picture starts in the art (spec "Group 71": x -176 and
  /// y 16 in the same frame).
  static const confettiOffset = Offset(-177, -47);

  /// Top left corners of the clouds, as [CelebrationHero] puts them.
  static const leftCloudOffset = Offset(-86, 79);
  static const rightCloudOffset = Offset(259.5, 101);

  /// Top and height of the Sprout-50 fade, and where along it the tint is
  /// complete (spec "Rectangle 26").
  static const fadeTop = 132.0;
  static const fadeHeight = 176.0;
  static const fadeFull = 0.2837;

  /// The colour matrix (for [ColorFilter.matrix]) that turns [from] into [to]
  /// and leaves white as it is: each channel is stretched so [from] lands on
  /// [to] and 1 stays at 1. The cloud art is [AppColors.plume50] with white
  /// detail.
  static List<double> recolorMatrix({required Color from, required Color to}) {
    // Colour channels are 0 to 1; the matrix's offsets are 0 to 255.
    const byte = 255.0;
    double scale(double from, double to) =>
        from >= 1 ? 1 : (1 - to) / (1 - from);
    final r = scale(from.r, to.r);
    final g = scale(from.g, to.g);
    final b = scale(from.b, to.b);
    return [
      ...[r, 0, 0, 0, (1 - r) * byte],
      ...[0, g, 0, 0, (1 - g) * byte],
      ...[0, 0, b, 0, (1 - b) * byte],
      ...const [0, 0, 0, 1, 0],
    ];
  }

  static final _cloudFilter = ColorFilter.matrix(
    recolorMatrix(from: AppColors.plume50, to: AppColors.sprout50),
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        // The art is centred in the width, and the fade runs the whole width.
        final artLeft = (box.maxWidth - CelebrationHero.artWidth) / 2;
        return CelebrationHero(
          owl: AppImages.playResultsOwl,
          owlOffset: owlOffset,
          height: height,
          overlay: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: leftCloudOffset.dx,
                top: leftCloudOffset.dy,
                child: ColorFiltered(
                  colorFilter: _cloudFilter,
                  child: const AppIllustration(
                    AppImages.createCelebrateCloudLeft,
                  ),
                ),
              ),
              Positioned(
                left: rightCloudOffset.dx,
                top: rightCloudOffset.dy,
                child: ColorFiltered(
                  colorFilter: _cloudFilter,
                  child: const AppIllustration(
                    AppImages.createCelebrateCloudRight,
                  ),
                ),
              ),
              Positioned(
                left: -artLeft,
                width: box.maxWidth,
                top: fadeTop,
                height: fadeHeight,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppGradients.fade(
                      AppColors.sprout50,
                      full: fadeFull,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: confettiOffset.dx,
                top: confettiOffset.dy,
                child: const AppIllustration(AppImages.playConfetti),
              ),
            ],
          ),
        );
      },
    );
  }
}
