import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/layout/app_tap_target.dart';
import '../../application/people_providers.dart';

/// "7 followers · 3 following" under a profile's name (D-35): each part
/// opens its list. B3, the numbers bold in the primary text colour, the
/// words secondary; each part a 48 touch target. Wraps when it can't fit.
class FollowCountsLine extends StatelessWidget {
  const FollowCountsLine({
    super.key,
    required this.followers,
    required this.following,
    required this.onFollowers,
    required this.onFollowing,
  });

  final int followers;
  final int following;
  final VoidCallback onFollowers;
  final VoidCallback onFollowing;

  static const followersKey = ValueKey('follow-counts-followers');
  static const followingKey = ValueKey('follow-counts-following');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.xs,
      children: [
        _CountLink(
          key: followersKey,
          count: followers,
          label: followersLabelOf(followers),
          onTap: onFollowers,
        ),
        ExcludeSemantics(
          child: Text(
            '·',
            style: AppTypography.b3.copyWith(color: colors.textSecondary),
          ),
        ),
        _CountLink(
          key: followingKey,
          count: following,
          label: followingLabelOf(following),
          onTap: onFollowing,
        ),
      ],
    );
  }
}

/// "7 followers": the count bold, then the rest of [label].
class _CountLink extends StatelessWidget {
  const _CountLink({
    super.key,
    required this.count,
    required this.label,
    required this.onTap,
  });

  final int count;

  /// "7 followers": starts with [count].
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final rest = label.substring('$count'.length);
    return AppTapTarget(
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$count',
                  style: AppTypography.b3Bold.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                TextSpan(text: rest),
              ],
            ),
            style: AppTypography.b3.copyWith(color: colors.textSecondary),
          ),
        ),
      ),
    );
  }
}
