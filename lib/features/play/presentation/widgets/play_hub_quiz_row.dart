import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../data/models/quiz.dart';
import '../../../home/presentation/widgets/home_meta_line.dart';

/// A quiz under "My quizzes" on the Play hub (frame 122, "Frame 1147" to
/// "Frame 1149"): its icon, the title (S1) over "ITE13 · 20 questions · Best
/// 85%" (C1 Grey-500) and a chevron.
///
/// 394×86 on the 428 frame: radius 16, a Grey-300 border and no fill (unlike
/// the Grey-50 Home list cards, so `AppListRow` does not fit). Inside the
/// border: 16 above, below and before the icon, and 8 after the chevron; the
/// design's 368 wide row leaves the chevron 9 from the card's edge, not 17.
/// The 40 slot of the icon (24, Plume-500) sits at the top of the 52 tall text
/// block, so it hangs 6 below the title's middle; the chevron (24, Plume-500)
/// is centred on the whole block.
///
/// The icon follows the kind of quiz: the clipboard with a check for a quiz
/// the AI generated (the Create sheet's "Quizzes" icon), the pen on a square
/// for one made by hand (its "Manual quiz" icon). The design's three rows
/// differ only in this icon (INC-29). A quiz that was not taken yet has no
/// "Best" part. The title takes up to two lines, the details one.
///
/// The whole row is the tap target; a null [onTap] makes it static.
class PlayHubQuizRow extends StatelessWidget {
  const PlayHubQuizRow({super.key, required this.quiz, required this.onTap});

  final Quiz quiz;
  final VoidCallback? onTap;

  /// Width and height of the slot of the icon, and the glyph inside it (and
  /// the chevron).
  static const iconSlot = 40.0;
  static const iconSize = 24.0;

  /// Space between the icon and the text (spec "Frame 1155": gap 10).
  static const _iconGap = 10.0;

  /// Space between the text and the chevron. The design's row spreads its two
  /// parts over 368 (a gap of 26 or more); a narrow phone gets the 8 it can
  /// spare.
  static const _chevronGap = AppSpacing.xs;

  /// The design's row ends 8 before the border, not 16 (see above).
  static const _padding = EdgeInsets.fromLTRB(
    AppSpacing.md,
    AppSpacing.md,
    AppSpacing.xs,
    AppSpacing.md,
  );

  /// The icon of [quiz]: see the class comment.
  static IconData iconOf(Quiz quiz) =>
      quiz.isAiGenerated ? AppIcons.clipboardCheck : AppIcons.squarePen;

  /// The parts of the details line, in order: the class, the question count
  /// and the best score when the quiz was taken.
  static List<String> detailsOf(Quiz quiz) => [
    if (quiz.classCode.isNotEmpty) quiz.classCode,
    countNoun(quiz.questionCount, 'question'),
    if (quiz.bestPercent case final best?) 'Best $best%',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final details = detailsOf(quiz);
    return Semantics(
      button: onTap != null,
      label: '${quiz.title}, ${details.join(', ')}',
      excludeSemantics: true,
      onTap: onTap,
      child: AppCard(
        onTap: onTap,
        color: Colors.transparent,
        pressedColor: AppColors.grey50,
        padding: _padding,
        child: Row(
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox.square(
                    dimension: iconSlot,
                    child: Center(
                      child: Icon(
                        iconOf(quiz),
                        size: iconSize,
                        color: colors.iconAccent,
                      ),
                    ),
                  ),
                  const SizedBox(width: _iconGap),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          quiz.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.s1.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        // The details line is 4 above and below (spec
                        // "Frame 1148": pad 4/0).
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xxs,
                          ),
                          child: HomeMetaLine(
                            parts: [
                              for (final part in details) TextSpan(text: part),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: _chevronGap),
            Icon(
              AppIcons.chevronRight,
              size: iconSize,
              color: colors.iconAccent,
            ),
          ],
        ),
      ),
    );
  }
}
