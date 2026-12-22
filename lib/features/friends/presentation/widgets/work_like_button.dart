import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/layout/app_tap_target.dart';

/// A heart and a count in a pill (D-43): the likes of shared work, or of a
/// comment ([compact]). Liked, the heart and the count are Ember on
/// Ember-50; otherwise grey on Grey-50 (a comment's is bare). Without
/// [onPressed] it only shows the count (the owner can't like their own
/// work), and says "12 likes" to a screen reader; with it, it is a toggle
/// button ("Like, 12 likes").
///
/// No frame draws it: the app's own, from the hearts the games use.
class WorkLikeButton extends StatelessWidget {
  const WorkLikeButton({
    super.key,
    required this.likes,
    required this.liked,
    this.onPressed,
    this.compact = false,
  });

  final int likes;
  final bool liked;
  final VoidCallback? onPressed;

  /// A comment's: smaller, with no fill until it is liked.
  final bool compact;

  static const likeLabel = 'Like';

  /// The pill's height, and a comment's.
  static const height = 36.0;
  static const compactHeight = 28.0;
  static const iconSize = 18.0;
  static const compactIconSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final count = countNoun(likes, 'like');
    final tint = liked ? AppColors.ember500 : colors.iconGrey;
    final fill = liked
        ? AppColors.ember50
        : compact
        ? Colors.transparent
        : AppColors.grey50;
    final pill = Container(
      height: compact ? compactHeight : height,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.xs : AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppRadii.xl5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            AppIcons.heart,
            size: compact ? compactIconSize : iconSize,
            color: tint,
          ),
          const SizedBox(width: AppSpacing.xxs),
          Text(
            '$likes',
            style: (compact ? AppTypography.c3Bold : AppTypography.b3Bold)
                .copyWith(
                  color: liked ? AppColors.ember700 : colors.textSecondary,
                ),
          ),
        ],
      ),
    );
    final onPressed = this.onPressed;
    if (onPressed == null) {
      return Semantics(label: count, excludeSemantics: true, child: pill);
    }
    return Semantics(
      button: true,
      toggled: liked,
      label: '$likeLabel, $count',
      excludeSemantics: true,
      child: AppTapTarget(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: pill,
        ),
      ),
    );
  }
}
