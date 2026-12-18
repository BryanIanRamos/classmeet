import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_list_row.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../application/missed_answer.dart';
import '../../application/semester_rush_controller.dart';
import 'rush_board.dart';
import 'rush_copy.dart';
import 'rush_panels.dart';
import 'your_answer.dart';

/// The end of a Semester Rush match (D-34): who won, the standings, the
/// awards, the XP and study points the user earned (or that saving them
/// failed), the questions they missed with the answers, and "Play again"
/// or "Done".
class RushResultsView extends StatelessWidget {
  const RushResultsView({
    super.key,
    required this.state,
    required this.onPlayAgain,
    required this.onDone,
  });

  final RushState state;
  final VoidCallback onPlayAgain;
  final VoidCallback onDone;

  static const rewardKey = ValueKey('rush-reward');
  static const playAgainKey = ValueKey('rush-play-again');
  static const doneKey = ValueKey('rush-done');

  static const _heroIconSize = 48.0;

  /// Room for "2nd" at large text sizes too.
  static const _placeWidth = 44.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final m = state.match;
    final awards = m.awards;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(
          AppIcons.trophy,
          size: _heroIconSize,
          color: AppColors.talon500,
        ),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          header: true,
          child: Text(
            RushCopy.winnerLine(m),
            textAlign: TextAlign.center,
            style: AppTypography.h5.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'You placed ${RushCopy.placeOf(m.rankOf(RushState.you))} with '
          '${RushCopy.credits(state.me.credits)}.',
          textAlign: TextAlign.center,
          style: AppTypography.b3.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        RushPanel(
          title: RushCopy.standingsHeading,
          children: [
            for (final p in m.standings)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: MergeSemantics(
                  child: Row(
                    children: [
                      SizedBox(
                        width: _placeWidth,
                        child: Text(
                          RushCopy.placeOf(m.rankOf(p.id)),
                          style: AppTypography.b3.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                      RushToken(match: m, id: p.id),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              RushCopy.who(m, p.id),
                              style: AppTypography.b2.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            Text(
                              RushCopy.scoreOf(p),
                              style: AppTypography.c1.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (awards.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          RushPanel(
            title: RushCopy.awardsHeading,
            children: [
              for (final MapEntry(key: award, value: id) in awards.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: AppListRow(
                    title: award.label,
                    subtitle: '${RushCopy.who(m, id)} · ${award.description}',
                    leadingIcon: AppIcons.award,
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Container(
          key: rewardKey,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.sky50,
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                RushCopy.rewardOf(state),
                style: AppTypography.b2.copyWith(color: AppColors.sky900),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                RushCopy.rewardDetail,
                style: AppTypography.c1.copyWith(color: AppColors.sky900),
              ),
            ],
          ),
        ),
        if (state.rewardFailed) ...[
          const SizedBox(height: AppSpacing.sm),
          const AppAlert(
            title: RushCopy.rewardFailed,
            tone: AppAlertTone.error,
            icon: AppIcons.circleX,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        RushPanel(
          title: RushCopy.reviewHeading,
          body: state.missed.isEmpty ? RushCopy.noMisses : null,
          children: [
            for (final MissedRound(:round, :given) in state.missed)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        round.question.prompt,
                        style: AppTypography.b3.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        RushCopy.answerIs(round.answer),
                        style: AppTypography.c1.copyWith(
                          color: AppColors.sprout700,
                        ),
                      ),
                      Text(
                        YourAnswer.lineOf(given),
                        style: AppTypography.c1.copyWith(
                          color: AppColors.ember700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          key: playAgainKey,
          label: RushCopy.playAgainLabel,
          expand: true,
          onPressed: onPlayAgain,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          key: doneKey,
          label: RushCopy.doneLabel,
          style: AppButtonStyle.outline,
          expand: true,
          onPressed: onDone,
        ),
      ],
    );
  }
}
