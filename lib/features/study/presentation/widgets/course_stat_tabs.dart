import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../data/models/study_class.dart';

/// The four counts under the course banner (frame 85).
enum CourseStat {
  reviewers(icon: AppIcons.bookOpen, singular: 'reviewer'),
  quizzes(
    icon: AppIcons.clipboardCheck,
    singular: 'quiz',
    plural: 'quizzes',
    tool: 'quiz',
  ),
  sets(icon: AppIcons.layers, singular: 'set', tool: 'flashcards'),
  planner(icon: AppIcons.notebookPen, singular: 'planner', tool: 'planner');

  const CourseStat({
    required this.icon,
    required this.singular,
    this.plural,
    this.tool,
  });

  final IconData icon;
  final String singular;

  /// The plural when it is not [singular] plus "s".
  final String? plural;

  /// The `/study/tool/<tool>` path segment of the screen this count opens (a
  /// `MaterialKind` name, as on My Materials, or the planner);
  /// null for [reviewers], which is the content of the page itself. Those
  /// screens are not designed yet (GAP-12), so they open ComingSoon.
  final String? tool;

  /// "11 reviewers", "1 planner".
  String label(StudyClass course) =>
      countNoun(countIn(course), singular, plural);

  int countIn(StudyClass course) => switch (this) {
    reviewers => course.reviewerCount,
    quizzes => course.quizCount,
    sets => course.setCount,
    planner => course.plannerCount,
  };
}

/// The row of count tiles under the banner (frame 85, "Frame 1157"): icon over
/// "11 reviewers", "8 quizzes", "5 sets" and "1 planner".
///
/// "Reviewers" is the selected tile (Sage-500 fill, white icon and text) and
/// the page shows the weekly reviewers. The others are Grey-50 tiles with a
/// Grey-300 outline, a Sage-500 icon and Sage-700 text. The design suggests
/// tabs, but only the reviewers have a screen, so tapping another tile calls
/// [onOpen] and the page opens its (ComingSoon) screen instead of switching.
///
/// The four tiles share the width, 8 apart, and are 80 high. Each tile's side
/// padding is 16, or 8 when the tile is narrower than [comfortableWidth]
/// (360dp: 76 wide), so "11 reviewers" still fits one line.
class CourseStatTabs extends StatelessWidget {
  const CourseStatTabs({super.key, required this.course, required this.onOpen});

  final StudyClass course;

  /// Called with the tapped tile, except for the selected one.
  final ValueChanged<CourseStat> onOpen;

  /// The selected tile.
  static const selected = CourseStat.reviewers;

  /// Gap between the tiles (Figma gap 8).
  static const gap = AppSpacing.xs;

  /// Tiles at least this wide keep the design's 16 side padding.
  static const comfortableWidth = 88.0;

  static const iconSize = 24.0;

  /// Gap between the icon and the label (Figma gap 8).
  static const iconGap = AppSpacing.xs;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final stat in CourseStat.values) ...[
          if (stat != CourseStat.values.first) const SizedBox(width: gap),
          Expanded(
            child: _StatTile(
              key: ValueKey('course-stat-${stat.name}'),
              stat: stat,
              label: stat.label(course),
              selected: stat == selected,
              onTap: () => onOpen(stat),
            ),
          ),
        ],
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    super.key,
    required this.stat,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final CourseStat stat;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return LayoutBuilder(
      builder: (context, box) {
        final side = box.maxWidth >= CourseStatTabs.comfortableWidth
            ? AppSpacing.md
            : AppSpacing.xs;
        return Semantics(
          selected: selected,
          child: AppCard(
            // The selected tile is static: it is the page itself.
            onTap: selected ? null : onTap,
            color: selected ? AppColors.sage500 : AppColors.grey50,
            borderColor: selected ? AppColors.sage500 : AppColors.grey300,
            padding: EdgeInsets.symmetric(
              horizontal: side,
              vertical: AppSpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  stat.icon,
                  size: CourseStatTabs.iconSize,
                  color: selected
                      ? colors.iconWhite
                      : colors.iconSecondaryAccent,
                ),
                const SizedBox(height: CourseStatTabs.iconGap),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.c3.copyWith(
                    color: selected
                        ? colors.textPrimaryWhite
                        : AppColors.sage700,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
