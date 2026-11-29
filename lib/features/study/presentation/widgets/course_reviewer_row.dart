import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/feedback/app_progress_bar.dart';
import '../../../../data/models/material.dart';
import '../../../home/presentation/widgets/home_meta_line.dart';

/// One weekly reviewer of a course (frame 85, "Frame 1220"): a file icon, "Week
/// 1: Computer Basics", a five-segment reading progress with its percentage,
/// where the material came from ("PDF · Merged from 2 files"), and a chevron.
///
/// The design draws the first row normally and weeks 2 to 4 muted, and does not
/// say why. This row mutes a reviewer the student has not started (nothing
/// read): Grey-400 title, source line and "0%", a Grey-100 track, Grey-300 file
/// icon and chevron, and a card whose outline is its own Grey-50 fill. A
/// started reviewer has the Grey-900 title, Grey-500 source line, Sage-500
/// progress on Grey-200, a Plume-500 file icon, a Grey-400 chevron and the
/// Grey-300 outline. Muted rows still open the reader.
///
/// The week is a prefix the screen adds ("Week 1: ..."): a material carries
/// its week apart from its title (INC-5). The icon sits at the top of the row
/// in a 48 square slot, as in the design, and so does the chevron (40 square).
class CourseReviewerRow extends StatelessWidget {
  const CourseReviewerRow({
    super.key,
    required this.material,
    required this.onTap,
  });

  final StudyMaterial material;
  final VoidCallback onTap;

  /// Side of the icon's slot (Figma "Navbar Top (Left Item)" 48x48).
  static const iconSlot = 48.0;

  /// Side of the chevron's slot (Figma "Button" 40x40).
  static const chevronSlot = 40.0;

  static const iconSize = 24.0;

  /// Gap between the icon and the text (Figma gap 10).
  static const iconGap = 10.0;

  /// Space before the chevron. Figma pins the chevron to the right edge
  /// ("space_between") and leaves 18 between it and the 244 wide text block at
  /// 428.
  static const chevronGap = 18.0;

  /// The progress bar is split into five segments, as on Home.
  static const progressSegments = 5;

  /// Gap on each side of the dot in the source line (Figma gap 10).
  static const sourceGap = HomeMetaLine.wideGap;

  /// Whether the student has read any of it.
  static bool isStarted(StudyMaterial m) => m.readDone > 0;

  /// "Week 1: Computer Basics"; just the title when it has no week.
  static String titleOf(StudyMaterial m) =>
      m.week == null ? m.title : 'Week ${m.week}: ${m.title}';

  /// The parts of the source line: where it came from, then the note and the
  /// size when it has them, e.g. "PDF", "Merged from 2 files".
  static List<String> sourceParts(StudyMaterial m) {
    final size = m.pagesOrSlides;
    return [
      m.source.label,
      if (m.sourceNote case final note? when note.isNotEmpty) note,
      if (size != null)
        m.source == MaterialSource.powerPoint
            ? countNoun(size, 'slide')
            : countNoun(size, 'page'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final muted = !isStarted(material);
    final percent = (material.fraction * 100).round();
    return AppCard(
      onTap: onTap,
      borderColor: muted ? AppColors.grey50 : AppColors.grey300,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox.square(
            dimension: iconSlot,
            child: Center(
              child: Icon(
                AppIcons.fileText,
                size: iconSize,
                color: muted ? colors.iconLightGrey : colors.iconAccent,
              ),
            ),
          ),
          const SizedBox(width: iconGap),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titleOf(material),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.s1.copyWith(
                    color: muted ? colors.textGrey : colors.textPrimary,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                  child: AppProgressBar(
                    value: material.fraction,
                    segments: progressSegments,
                    label: '$percent%',
                    trackColor: muted ? AppColors.grey100 : AppColors.grey200,
                    labelColor: muted ? colors.textGrey : null,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                  child: HomeMetaLine(
                    gap: sourceGap,
                    parts: [
                      for (final part in sourceParts(material))
                        TextSpan(
                          text: part,
                          style: muted
                              ? TextStyle(color: colors.textGrey)
                              : null,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: chevronGap),
          SizedBox.square(
            dimension: chevronSlot,
            child: Center(
              child: Icon(
                AppIcons.chevronRight,
                size: iconSize,
                color: muted ? colors.iconLightGrey : colors.iconGrey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
