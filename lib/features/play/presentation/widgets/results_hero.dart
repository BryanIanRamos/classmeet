import 'package:flutter/material.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/display/app_illustration.dart';
import '../../../../core/widgets/display/celebration_hero.dart';

/// The celebration art at the top of the results (frame 132, "Frame 1183"):
/// the shared [CelebrationHero] (the Talon glow, the clouds and the fade) on
/// the frame's Sprout-50 page, with the confetti over the clouds and the
/// cheering Ollie in front.
///
/// The art is 231 tall here: the page starts there, over the 308 of the art
/// (spec: the art from 63, "Frame 1149" at 294). Ollie stands at (122.5, 71)
/// in it and the confetti, 768 wide, starts at (-177, -47), cut by the frame.
/// The page is Sprout-50 where 118's is Plume-50 (INC-36): the hero recolours
/// its clouds and fades to it.
class ResultsHero extends StatelessWidget {
  const ResultsHero({super.key});

  /// How much of the art shows.
  static const height = 231.0;

  /// The page under the art (spec 132: Sprout-50).
  static const pageColor = AppColors.sprout50;

  /// Where Ollie's picture starts in the art (spec "Group 63": x 123.5 and y
  /// 134 in a frame at 1 and 63).
  static const owlOffset = Offset(122.5, 71);

  /// Where the confetti picture starts in the art (spec "Group 71": x -176 and
  /// y 16 in the same frame).
  static const confettiOffset = Offset(-177, -47);

  @override
  Widget build(BuildContext context) {
    return CelebrationHero(
      owl: AppImages.playResultsOwl,
      owlOffset: owlOffset,
      height: height,
      pageColor: pageColor,
      overlay: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: confettiOffset.dx,
            top: confettiOffset.dy,
            child: const AppIllustration(AppImages.playConfetti),
          ),
        ],
      ),
    );
  }
}
