import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/layout/app_tap_target.dart';

/// "More ways to import ⌄" under the source tiles (frame 86): a C2 grey label,
/// 12 gap and a 24 chevron, centred in a 24 high row.
///
/// The design shows the row but no list behind it (GAP-13): a tap opens the
/// other ways under it ([expanded]: the chevron points up) and closes them.
class AddReviewerMoreWays extends StatelessWidget {
  const AddReviewerMoreWays({
    super.key,
    required this.onTap,
    this.expanded = false,
  });

  final bool expanded;

  /// Gap between the label and the chevron.
  static const gap = AppSpacing.sm;

  /// Height of the row and size of the chevron.
  static const height = 24.0;

  final VoidCallback onTap;

  static const label = 'More ways to import';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // 24 tall; the touch target and node grow to 48 (13.3).
    return AppTapTarget(
      child: Semantics(
        button: true,
        expanded: expanded,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            height: height,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.c2.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: gap),
                Icon(
                  expanded ? AppIcons.chevronUp : AppIcons.chevronDown,
                  size: height,
                  color: colors.iconGrey,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
