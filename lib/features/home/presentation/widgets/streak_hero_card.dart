import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/display/app_illustration.dart';

/// The "Current streak" card of SS1: "CURRENT STREAK" (C2), the [days] ("6
/// days", H1) and a line of encouragement (B3), all Grey-900, beside the
/// flame art; Ember-100 with an Ember-300 border, radius 20, 22 inside, 14
/// between the text and the art.
///
/// With no streak the line invites a first study day (provisional, GAP-50).
class StreakHeroCard extends StatelessWidget {
  const StreakHeroCard({super.key, required this.days});

  final int days;

  static const eyebrow = 'CURRENT STREAK';
  static const encouragement = 'A little practice each day adds up.';
  static const startLine = 'Study today to start a streak.';

  /// Inner padding (spec "Current streak": 22).
  static const padding = 22.0;

  /// Space between the text and the flame (spec: 14).
  static const artGap = 14.0;

  /// The flame's most of the row: 122 of 334 at 428 wide; on narrower
  /// screens it shrinks with the card, leaving the text room.
  static const artShare = 0.38;

  /// Space between the three lines (spec "Streak count": 5).
  static const lineGap = 5.0;

  @override
  Widget build(BuildContext context) {
    final color = AppSemanticColors.fixedLight.textPrimary;
    return AppCard(
      color: AppColors.ember100.fixedLight,
      pressedColor: AppColors.ember100.fixedLight,
      borderColor: AppColors.ember300.fixedLight,
      radius: AppRadii.lg,
      padding: const EdgeInsets.all(padding),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final art = math.min(
            AppImages.homeStreakFlame.width,
            (constraints.maxWidth - artGap) * artShare,
          );
          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eyebrow,
                      style: AppTypography.c2.copyWith(color: color),
                    ),
                    const SizedBox(height: lineGap),
                    // One line: it shrinks rather than wrap on narrow screens.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        countNoun(days, 'day'),
                        style: AppTypography.h1.copyWith(color: color),
                      ),
                    ),
                    const SizedBox(height: lineGap),
                    Text(
                      days > 0 ? encouragement : startLine,
                      style: AppTypography.b3.copyWith(color: color),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: artGap),
              AppIllustration(
                AppImages.homeStreakFlame,
                width: art,
                height:
                    art /
                    AppImages.homeStreakFlame.width *
                    AppImages.homeStreakFlame.height,
              ),
            ],
          );
        },
      ),
    );
  }
}
