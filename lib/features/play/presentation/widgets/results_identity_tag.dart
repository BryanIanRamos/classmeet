import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// What a [ResultsIdentityTag] says, with its colours.
enum ResultsIdentityTagKind {
  /// The student shows a nickname (frame 132, "Big Mac"): Sage-500.
  nickname('Nickname', AppColors.sage500, AppColors.sage50),

  /// The student hides their identity ("Anonymous Hoot"): Sage-500.
  anonymous('Anonymous', AppColors.sage500, AppColors.sage50),

  /// The current user's own row ("Owl_4821"): Sprout-500.
  you('You', AppColors.sprout500, AppColors.sprout50);

  const ResultsIdentityTagKind(this.label, this.fill, this.textColor);

  final String label;

  /// Fill of the pill.
  final Color fill;

  /// The colour of the label.
  final Color textColor;
}

/// The small pill beside a name on the leaderboard (frame 132, "Frame 1312":
/// "Nickname", "Anonymous", "You"): a rounded Sage or Sprout pill with a bold
/// label.
///
/// The design sets the label at 6/14 Bold, which the type scale has no step
/// for (INC-7); it is C3 Bold (10/14) here (INC-33), so the pill is as tall as
/// drawn (14, the C3 line) but wider than the 40 of "Nickname" in the design.
/// The pill has 4 at each side of the label (the design has 3, which is not a
/// step of the spacing scale). It grows with the text size.
class ResultsIdentityTag extends StatelessWidget {
  const ResultsIdentityTag({super.key, required this.kind});

  final ResultsIdentityTagKind kind;

  /// Space between the edge of the pill and its label (spec 132, "Frame
  /// 1312": 3).
  static const padding = AppSpacing.xxs;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: kind.fill,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadii.xxl)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: padding),
        child: Text(
          kind.label,
          maxLines: 1,
          softWrap: false,
          style: AppTypography.c3Bold.copyWith(color: kind.textColor),
        ),
      ),
    );
  }
}
