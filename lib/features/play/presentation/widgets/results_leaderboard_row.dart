import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_avatar.dart';
import '../../../../data/models/leaderboard.dart';
import 'results_identity_tag.dart';

/// How the circle with a row's rank number looks (frame 132, "Button" 30×30).
enum ResultsRankLook {
  /// First place: Talon-300 with a Talon-700 number.
  first(AppColors.talon300, AppColors.talon700),

  /// The other places (2 and 3 in the design): Grey-300 with a Grey-500
  /// number.
  other(AppColors.grey300, AppColors.grey500),

  /// The current user's row: Sprout-300 with a Sprout-900 number.
  you(AppColors.sprout300, AppColors.sprout900),

  /// The row in the privacy sheet's preview (133): Grey-100 with a Grey-400
  /// number, as a row that is not ranked yet.
  preview(AppColors.grey100, AppColors.grey400);

  const ResultsRankLook(this.fill, this.numberColor);

  final Color fill;
  final Color numberColor;
}

/// One ranked row of the leaderboard (frame 132, "Frame 1210" to "Frame
/// 1213"): the rank in a circle, a 48 avatar with the green status dot, the
/// name (B3) with its identity tag, "4:12 · 100%" under it (C3 Grey-500), and
/// the score "20/20" at the end (C2).
///
/// The row is 56 tall (the 48 avatar and 4 above and below) and has 8 at its
/// sides, 8 between the rank, the avatar and the name. The current user's row
/// ([LeaderboardEntry.isYou]) is highlighted: a fade from nothing to Sprout-300
/// from the start to the end of the row, radius 20, with a Sprout rank circle
/// and the "You" tag in place of the identity tag. Pass [onTap] to make it a
/// button (the user's row opens the ranking privacy sheet, 133).
///
/// The tag says how the student appears: a nickname or anonymous; a display
/// name has none. An anonymous student has a Talon-300 avatar with a mask. The
/// design gives every student an avatar colour of their own; the model has
/// none, so it comes from the first letter of the name (see [avatarTint]).
///
/// With [preview] the row is the one in the privacy sheet's preview (133): 48
/// tall with nothing around it, no highlight, the muted rank circle and the
/// identity tag even for the current user.
///
/// The tag sits beside the name; where the two do not fit side by side (a
/// narrow screen, large text) it drops under the name, and a name too long for
/// the row alone is cut.
class ResultsLeaderboardRow extends StatelessWidget {
  const ResultsLeaderboardRow({
    super.key,
    required this.entry,
    this.preview = false,
    this.onTap,
    this.tapHint,
  });

  final LeaderboardEntry entry;
  final bool preview;
  final VoidCallback? onTap;

  /// What a screen reader says a tap on the row does; only read for a row with
  /// [onTap].
  final String? tapHint;

  /// Diameter of the rank circle (spec 132: "Button" 30).
  static const rankSize = 30.0;

  /// Space between the rank, the avatar and the name (spec: gap 8).
  static const gap = AppSpacing.xs;

  /// Space between the name and its tag (spec "Frame 1328": gap 10).
  static const tagGap = 10.0;

  /// Space around a row of the leaderboard (spec "Frame 1210": padding 4 and
  /// 8).
  static const padding = EdgeInsets.symmetric(
    vertical: AppSpacing.xxs,
    horizontal: AppSpacing.xs,
  );

  /// Corner radius of the highlighted row (spec "Frame 1213": 20).
  static const highlightRadius = AppRadii.lg;

  /// The three tints an avatar takes from the first letter of its name.
  /// With them the design's students get their colours: "J" Sprout-300, "B"
  /// Sky-500 and "O" Plume-300.
  static const avatarTints = [
    AppColors.sky500,
    AppColors.plume300,
    AppColors.sprout300,
  ];

  /// Fill of the avatar of an anonymous student (spec 132: Talon-300).
  static const anonymousTint = AppColors.talon300;

  /// The avatar colour of a student called [name]: one of [avatarTints],
  /// chosen by the first letter (not case sensitive).
  static Color avatarTint(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return avatarTints.first;
    final initial = trimmed.substring(0, 1).toUpperCase();
    return avatarTints[initial.codeUnitAt(0) % avatarTints.length];
  }

  /// The look of the rank circle of [entry].
  static ResultsRankLook rankLook(
    LeaderboardEntry entry, {
    bool preview = false,
  }) {
    if (preview) return ResultsRankLook.preview;
    if (entry.isYou) return ResultsRankLook.you;
    return entry.rank == 1 ? ResultsRankLook.first : ResultsRankLook.other;
  }

  /// The tag beside the name of [entry], or null when there is none: "You"
  /// for the current user, else how the student appears.
  static ResultsIdentityTagKind? tagOf(
    LeaderboardEntry entry, {
    bool preview = false,
  }) {
    if (entry.isYou && !preview) return ResultsIdentityTagKind.you;
    return switch (entry.visibility) {
      RankingVisibility.displayName => null,
      RankingVisibility.nickname => ResultsIdentityTagKind.nickname,
      RankingVisibility.anonymous => ResultsIdentityTagKind.anonymous,
    };
  }

  /// A time as the rows write it: "4:12" (minutes and seconds), "1:02:03"
  /// from an hour on.
  static String durationLabel(Duration duration) {
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (duration.inHours < 1) return '${duration.inMinutes}:$seconds';
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    return '${duration.inHours}:$minutes:$seconds';
  }

  /// "4:12 · 100%", the line under the name.
  static String statsLabel(LeaderboardEntry entry) =>
      '${durationLabel(entry.duration)} · ${entry.percent}%';

  /// "20/20", at the end of the row.
  static String scoreLabel(LeaderboardEntry entry) =>
      '${entry.correct}/${entry.total}';

  /// What a screen reader says for the row.
  static String semanticLabelOf(
    LeaderboardEntry entry, {
    bool preview = false,
  }) {
    final tag = tagOf(entry, preview: preview);
    return [
      'Rank ${entry.rank}',
      entry.name,
      if (tag != null) tag.label,
      durationLabel(entry.duration),
      '${entry.percent}%',
      '${entry.correct} of ${entry.total} correct',
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final highlighted = entry.isYou && !preview;
    final row = Padding(
      padding: preview ? EdgeInsets.zero : padding,
      child: Row(
        children: [
          _Rank(
            number: entry.rank,
            look: rankLook(entry, preview: preview),
          ),
          const SizedBox(width: gap),
          _avatar(),
          const SizedBox(width: gap),
          Expanded(
            child: _Identity(entry: entry, preview: preview),
          ),
          const SizedBox(width: gap),
          Text(
            scoreLabel(entry),
            maxLines: 1,
            style: AppTypography.c2.copyWith(color: context.colors.textPrimary),
          ),
        ],
      ),
    );
    Widget content = highlighted
        ? DecoratedBox(
            decoration: BoxDecoration(
              gradient: AppGradients.fade(
                AppColors.sprout300,
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: const BorderRadius.all(
                Radius.circular(highlightRadius),
              ),
            ),
            child: row,
          )
        : row;
    if (onTap != null) {
      content = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: content,
      );
    }
    return Semantics(
      container: true,
      button: onTap != null,
      label: semanticLabelOf(entry, preview: preview),
      hint: onTap != null ? tapHint : null,
      onTap: onTap,
      excludeSemantics: true,
      child: content,
    );
  }

  Widget _avatar() {
    if (entry.visibility == RankingVisibility.anonymous) {
      return const AppAvatar.icon(
        icon: AppIcons.venetianMask,
        size: AppAvatarSize.large,
        showStatus: true,
        backgroundColor: anonymousTint,
      );
    }
    return AppAvatar.letter(
      letter: entry.name,
      size: AppAvatarSize.large,
      showStatus: true,
      backgroundColor: avatarTint(entry.name),
    );
  }
}

/// The circle with the rank number.
class _Rank extends StatelessWidget {
  const _Rank({required this.number, required this.look});

  final int number;
  final ResultsRankLook look;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: look.fill, shape: BoxShape.circle),
      child: SizedBox.square(
        dimension: ResultsLeaderboardRow.rankSize,
        child: Center(
          // A rank in the hundreds, or large text, shrinks to stay in the
          // circle.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$number',
              maxLines: 1,
              style: AppTypography.b3Bold.copyWith(color: look.numberColor),
            ),
          ),
        ),
      ),
    );
  }
}

/// The name with its tag, and the line of time and percent under it.
class _Identity extends StatelessWidget {
  const _Identity({required this.entry, required this.preview});

  final LeaderboardEntry entry;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tag = ResultsLeaderboardRow.tagOf(entry, preview: preview);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The tag follows the name, and drops under it where the two do not
        // fit side by side.
        Wrap(
          spacing: ResultsLeaderboardRow.tagGap,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              entry.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.b3.copyWith(color: colors.textPrimary),
            ),
            if (tag != null) ResultsIdentityTag(kind: tag),
          ],
        ),
        Text(
          ResultsLeaderboardRow.statsLabel(entry),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.c3.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}
