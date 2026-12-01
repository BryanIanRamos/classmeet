import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../data/models/create.dart';
import '../../../home/presentation/widgets/home_meta_line.dart';

/// A draft under "Continue creating" (frame 121, "Frame 1147"): a square-pen
/// icon, the title (S1), "Manual quiz · Draft" (C1) and a chevron, in the
/// Home list card (Grey-50, Grey-300 border, radius 16, 86 tall).
///
/// The icon and the chevron are Plume-500, as in the frame. The icon is
/// level with the top of the text (its 40 slot sits at the top of the 52-tall
/// row), the chevron is centred on the row. Figma lays the row out 368 wide in
/// the 394 card, 8 wider than the padding allows, so the chevron sits 8 closer
/// to the edge than the 16 of padding would put it; the right padding is 8
/// here to match. A long title wraps to a second line.
class CreateDraftCard extends StatelessWidget {
  const CreateDraftCard({super.key, required this.draft, required this.onTap});

  final Draft draft;
  final VoidCallback onTap;

  /// Padding of the card: 16, but 8 on the right (see the class comment).
  static const padding = EdgeInsets.fromLTRB(
    AppSpacing.md,
    AppSpacing.md,
    AppSpacing.xs,
    AppSpacing.md,
  );

  /// The icon slot (spec: a 40 button holding a 24 icon) and the gap to the
  /// text (spec: 10).
  static const iconSlot = 40.0;
  static const iconSize = 24.0;
  static const iconGap = 10.0;

  /// Space between the text and the chevron (spec: at least 26; narrower
  /// phones need the room).
  static const chevronGap = AppSpacing.md;

  /// Space above and below the caption (spec "Frame 1148": 4).
  static const _captionPadding = AppSpacing.xxs;

  /// The caption's last part: every draft is unfinished.
  static const stateLabel = 'Draft';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      onTap: onTap,
      padding: padding,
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
                      AppIcons.squarePen,
                      size: iconSize,
                      color: colors.iconAccent,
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
                        draft.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.s1.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: _captionPadding,
                        ),
                        child: HomeMetaLine(
                          parts: [
                            TextSpan(text: draft.tool.label),
                            const TextSpan(text: stateLabel),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: chevronGap),
          Icon(AppIcons.chevronRight, size: iconSize, color: colors.iconAccent),
        ],
      ),
    );
  }
}
