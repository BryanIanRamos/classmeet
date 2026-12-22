import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/app_tap_target.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../core/widgets/selection/app_toggle.dart';
import '../../../../data/models/sharing.dart';
import '../../../../data/providers.dart';
import '../../../../data/repositories/repository_exception.dart';
import '../../../planner/presentation/widgets/plan_row.dart';
import '../../../play/presentation/widgets/discussion_sheet.dart';
import '../../application/sharing_providers.dart';

/// "Quiz insights" (v2 CF16, `/friends/insights/:quizId`): how a quiz the
/// student made is doing, from the insights action on its setup page.
///
/// The quiz's title, Plays / Average / Finished tiles, "Your quiz helped
/// 128 students review" with the helpful comments, "Hardest questions"
/// (each opens its discussion), "Show ranking on this quiz" (shared with
/// the share sheet, CF14) and "Edit quiz", which opens the quiz in the
/// quiz editor (D-41; GAP-57). A quiz nobody played says so in the card and
/// lists no hardest questions (GAP-71).
///
/// Lo-fi kit → tokens (INC-98): title S1 (drawn 18/700); tiles Grey-50 r16
/// (drawn r14) with an S1 value (drawn 19/700) over a C1 Grey-500 label;
/// the card a Grey-50 AppCard with S2 over C1; "Hardest questions" a
/// SectionHeader; rows the planner's [PlanRow] (comment glyph; drawn a
/// book); the toggle line B2 with an [AppToggle]; "Edit quiz" a Large
/// filled button.
class CreatorStatsScreen extends ConsumerStatefulWidget {
  const CreatorStatsScreen({super.key, required this.quizId});

  final String quizId;

  static const title = 'Quiz insights';
  static const playsLabel = 'Plays';
  static const averageLabel = 'Average';
  static const finishedLabel = 'Finished';
  static const hardestTitle = 'Hardest questions';
  static const rankingLabel = 'Show ranking on this quiz';
  static const editLabel = 'Edit quiz';
  static const noPlaysTitle = 'No one has played your quiz yet';
  static const noPlaysLine = 'Share it with your class to see how it does.';
  static const saveFailed = "Couldn't save the change";
  static const saveFailedMessage = 'Check your connection and try again.';

  static const rankingKey = ValueKey('insights-ranking');

  /// "71%".
  static String percentOf(double share) => '${(share * 100).round()}%';

  /// "Your quiz helped 128 students review".
  static String helpedOf(int plays) =>
      'Your quiz helped ${countNoun(plays, 'student')} review';

  /// "42 people found your comments helpful".
  static String helpfulOf(int count) =>
      '${countNoun(count, 'person', 'people')} found your comments helpful';

  /// "Q8 · Input vs output devices".
  static String questionTitleOf(HardQuestion q) => 'Q${q.number} · ${q.title}';

  /// "38% correct · 24 comments".
  static String questionLineOf(HardQuestion q) =>
      '${percentOf(q.correctShare)} correct · '
      '${countNoun(q.comments, 'comment')}';

  @override
  ConsumerState<CreatorStatsScreen> createState() => _CreatorStatsScreenState();
}

class _CreatorStatsScreenState extends ConsumerState<CreatorStatsScreen> {
  /// The ranking as the student set it here; null to follow the stats.
  bool? _ranking;
  var _failed = false;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.quizSetup(widget.quizId));
    }
  }

  Future<void> _setRanking(bool show, bool before) async {
    setState(() {
      _ranking = show;
      _failed = false;
    });
    try {
      await ref
          .read(sharingRepositoryProvider)
          .setShowRanking(widget.quizId, show: show);
      // The share sheet reads the same setting.
      ref.invalidate(shareSettingsProvider(widget.quizId));
    } on RepositoryException {
      if (!mounted) return;
      setState(() {
        _ranking = before;
        _failed = true;
      });
    }
  }

  void _openQuestion(HardQuestion q) => showDiscussionSheet(
    context,
    questionId: q.questionId,
    onReport: (comment) => context.push(Routes.reportComment(comment.id)),
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final view = ref.watch(creatorStatsProvider(widget.quizId));
    final stats = view.value;
    final Widget body;
    if (stats != null) {
      body = _content(context, stats);
    } else if (view.hasError && !view.isLoading) {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ErrorState(
          onRetry: () => ref.invalidate(creatorStatsProvider(widget.quizId)),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }
    return Scaffold(
      backgroundColor: colors.surfaceWhite,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNavbarTop(title: CreatorStatsScreen.title, onBack: _back),
            Expanded(child: body),
            if (stats != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: AppButton(
                  label: CreatorStatsScreen.editLabel,
                  expand: true,
                  onPressed: () =>
                      context.push(Routes.manualQuizEdit(widget.quizId)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, CreatorStats stats) {
    final colors = context.colors;
    final ranking = _ranking ?? stats.showRanking;
    final played = stats.plays > 0;
    final blocks = <Widget>[
      Semantics(
        header: true,
        child: Text(
          stats.title,
          style: AppTypography.s1.copyWith(color: colors.textPrimary),
        ),
      ),
      Row(
        children: [
          Expanded(
            child: _Tile(
              value: '${stats.plays}',
              label: CreatorStatsScreen.playsLabel,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _Tile(
              value: played ? CreatorStatsScreen.percentOf(stats.average) : '–',
              label: CreatorStatsScreen.averageLabel,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _Tile(
              value: played
                  ? CreatorStatsScreen.percentOf(stats.finished)
                  : '–',
              label: CreatorStatsScreen.finishedLabel,
            ),
          ),
        ],
      ),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              played
                  ? CreatorStatsScreen.helpedOf(stats.plays)
                  : CreatorStatsScreen.noPlaysTitle,
              style: AppTypography.s2.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              played
                  ? CreatorStatsScreen.helpfulOf(stats.helpfulComments)
                  : CreatorStatsScreen.noPlaysLine,
              style: AppTypography.c1.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
      if (stats.hardest.isNotEmpty)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeader(title: CreatorStatsScreen.hardestTitle),
            const SizedBox(height: AppSpacing.xxs),
            for (final (i, q) in stats.hardest.indexed) ...[
              if (i > 0) const SizedBox(height: AppSpacing.xs),
              PlanRow(
                icon: AppIcons.messageCircle,
                title: CreatorStatsScreen.questionTitleOf(q),
                subtitle: CreatorStatsScreen.questionLineOf(q),
                onTap: () => _openQuestion(q),
              ),
            ],
          ],
        ),
      // One node with the toggle, at least 48 tall (13.3).
      AppTapTarget(
        child: Row(
          key: CreatorStatsScreen.rankingKey,
          children: [
            Expanded(
              child: Text(
                CreatorStatsScreen.rankingLabel,
                style: AppTypography.b2.copyWith(color: colors.textPrimary),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            AppToggle(
              value: ranking,
              onChanged: (v) => _setRanking(v, ranking),
            ),
          ],
        ),
      ),
      if (_failed)
        AppAlert(
          title: CreatorStatsScreen.saveFailed,
          message: CreatorStatsScreen.saveFailedMessage,
          tone: AppAlertTone.error,
          onClose: () => setState(() => _failed = false),
        ),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      children: [
        for (final (i, block) in blocks.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          block,
        ],
      ],
    );
  }
}

/// A number over its label on Grey-50.
class _Tile extends StatelessWidget {
  const _Tile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: AppTypography.s1.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xxs / 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.c1.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
