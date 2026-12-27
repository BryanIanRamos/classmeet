import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../data/models/study_class.dart';

/// The colours of a class row's icon tile: a light fill and the glyph on it.
///
/// The design shows the tile in Plume, Sage and Sky (frame 93) without a rule,
/// so the tones simply rotate down the list. The glyph colours are measured on
/// the reference: Plume-500, Sage-500 and Sky-700.
enum ClassTone {
  plume(AppColors.plume100, AppColors.plume500),
  sky(AppColors.sky100, AppColors.sky700),
  sage(AppColors.sage100, AppColors.sage500);

  const ClassTone(this.tile, this.glyph);

  /// Fill of the 40 square tile.
  final Color tile;

  /// Colour of the book icon on the tile.
  final Color glyph;

  /// The tone of the class at [index] in the student's list.
  static ClassTone at(int index) => values[index % values.length];
}

/// One class in My Classes (frame 93, "Frame 1221"): a library icon on a
/// tinted tile, "CODE - Title", the teacher, and either "You're all caught up"
/// or a green dot with "N new updates", then a chevron.
///
/// It is the Home list card (Grey-50, Grey-300 border, radius 16, padding 16:
/// 100 high with three text lines) with the colours of this screen: black S1
/// title, a Grey-400 chevron and a tinted icon tile, none of which
/// `AppListRow` offers. The title ellipsizes on one line, as the design's
/// "ITE13 - Intermediate Progr..." does. The tile is centred on the text; the
/// chevron sits at the top of the row, as in the design.
class ClassesRow extends StatelessWidget {
  const ClassesRow({
    super.key,
    required this.studyClass,
    required this.tone,
    required this.onTap,
  });

  final StudyClass studyClass;
  final ClassTone tone;
  final VoidCallback onTap;

  /// Side of the icon tile and of the chevron's slot (Figma "Button" 40x40).
  static const slot = 40.0;

  static const iconSize = 24.0;

  /// Gap between the tile and the text (Figma gap 10).
  static const tileGap = 10.0;

  /// Space before the chevron.
  static const chevronGap = AppSpacing.md;

  /// Gap between the title, the teacher and the status (Figma gap 4).
  static const lineGap = AppSpacing.xxs;

  /// Size of the green dot, and its gap to "N new updates" (Figma gap 10).
  static const dotSize = 8.0;
  static const dotGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final c = studyClass;
    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: slot,
                  height: slot,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tone.tile,
                    borderRadius: const BorderRadius.all(
                      Radius.circular(AppRadii.xs),
                    ),
                  ),
                  child: Icon(
                    AppIcons.libraryBig,
                    size: iconSize,
                    color: tone.glyph,
                  ),
                ),
                const SizedBox(width: tileGap),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${c.code} - ${c.title}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.s1.copyWith(
                          color: AppColors.grey900,
                        ),
                      ),
                      const SizedBox(height: lineGap),
                      Text(
                        c.teacher,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.c1.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: lineGap),
                      _Status(newUpdates: c.newUpdates),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: chevronGap),
          SizedBox.square(
            dimension: slot,
            child: Center(
              child: Icon(
                AppIcons.chevronRight,
                size: iconSize,
                color: colors.iconGrey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The last line of a row: "You're all caught up", or the dot and "1 new
/// update" / "N new updates" in Sage.
class _Status extends StatelessWidget {
  const _Status({required this.newUpdates});

  final int newUpdates;

  @override
  Widget build(BuildContext context) {
    if (newUpdates <= 0) {
      return Text(
        "You're all caught up",
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.c3.copyWith(color: context.colors.textGrey),
      );
    }
    return Row(
      children: [
        const ExcludeSemantics(
          child: DecoratedBox(
            key: ValueKey('class-new-dot'),
            decoration: BoxDecoration(
              color: AppColors.sage500,
              shape: BoxShape.circle,
            ),
            child: SizedBox.square(dimension: ClassesRow.dotSize),
          ),
        ),
        const SizedBox(width: ClassesRow.dotGap),
        Flexible(
          child: Text(
            countNoun(newUpdates, 'new update'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.c3.copyWith(color: AppColors.sage700),
          ),
        ),
      ],
    );
  }
}
