import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/clock.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../data/models/learning_progress.dart';
import '../../application/planner_providers.dart';
import '../widgets/mastery_trend_chart.dart';
import '../widgets/plan_row.dart';
import '../widgets/topic_mastery_bar.dart';

/// Learning progress (v2 AP9, `/home/progress`): from the planner's bar
/// action (AP6, INC-52).
///
/// Range chips (This week, Month, Semester; Semester first, as drawn);
/// "Before vs now · Data Structures" (the start tile, the Sage-500 "Now"
/// tile, the change line); "Mastery trend" ([MasteryTrendChart]); "Topics"
/// (the first three, "View all" → AP10); and rows to the weekly recap
/// (AP11) and deadlines (AP12).
///
/// A student without quiz results gets an empty state in place of the two
/// cards and the topics (GAP-66). The lo-fi kit maps to tokens (INC-92):
/// card titles B3 bold, tile labels C2, values H5 (drawn 24/700), lines C1;
/// cards radius 16 (drawn 14), padding 16, tiles padding 12; content padded
/// 20/16, 14 apart.
class LearningProgressScreen extends ConsumerStatefulWidget {
  const LearningProgressScreen({super.key});

  static const title = 'Progress';
  static const trendTitle = 'Mastery trend';
  static const topicsTitle = 'Topics';
  static const viewAllLabel = 'View all';
  static const nowLabel = 'Now';
  static const recapTitle = 'Weekly recap';
  static const recapSubtitle = 'Your week in one card';
  static const deadlinesTitle = 'Deadlines and projects';
  static const emptyTitle = 'No progress yet';
  static const emptyMessage = 'Take a quiz and your progress shows here.';

  /// AP9 lists the first three topics; "View all" shows the rest.
  static const shownTopics = 3;

  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );
  static const _gap = 14.0;
  static const _cardGap = 10.0;
  static const _tilePadding = AppSpacing.sm;

  static Key rangeKeyOf(ProgressRange range) =>
      ValueKey('progress-range-${range.name}');

  /// "Before vs now · Data Structures".
  static String compareTitleOf(String subject) => 'Before vs now · $subject';

  /// "+28 points since you started. You now get linked lists right 4 out of
  /// 5 times."
  static String changeLineOf(LearningProgress progress) {
    final since = switch (progress.range) {
      ProgressRange.week => 'this week',
      ProgressRange.month => 'this month',
      ProgressRange.semester => 'since you started',
    };
    final points = progress.deltaPoints;
    final change = points == 0
        ? 'No change $since.'
        : '${points > 0 ? '+' : '−'}${countNoun(points.abs(), 'point')} '
              '$since.';
    final highlight = progress.highlight;
    if (highlight == null) return change;
    return '$change You now get ${highlight.topic} right ${highlight.right} '
        'out of ${highlight.outOf} times.';
  }

  /// "Weekly recap · Oct 3–9".
  static String recapTitleOf(WeeklyRecap? recap) => recap == null
      ? recapTitle
      : '$recapTitle · ${dayRangeOf(recap.start, recap.end)}';

  /// "3 due this week".
  static String dueLineOf(int? count) => switch (count) {
    null => 'Exams, tasks and group projects',
    0 => 'Nothing due this week',
    final n => '$n due this week',
  };

  @override
  ConsumerState<LearningProgressScreen> createState() =>
      _LearningProgressScreenState();
}

class _LearningProgressScreenState
    extends ConsumerState<LearningProgressScreen> {
  ProgressRange _range = ProgressRange.semester;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.studyPlan);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final provider = progressProvider(_range);
    final view = ref.watch(provider);
    final progress = view.value;

    final Widget body;
    if (progress != null) {
      body = _content(progress);
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: LearningProgressScreen._padding,
          child: ErrorState(onRetry: () => ref.invalidate(provider)),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }

    return Material(
      color: colors.surfaceWhite,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNavbarTop(title: LearningProgressScreen.title, onBack: _back),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _content(LearningProgress progress) {
    final now = ref.watch(clockProvider)();
    final subjectId = progress.subjectId;
    final mastery = subjectId == null
        ? null
        : ref.watch(subjectMasteryProvider(subjectId)).value;
    final recap = ref.watch(weeklyRecapProvider).value;
    final items = ref.watch(plannerItemsProvider).value;
    final due = items == null ? null : dueThisWeekOf(items, now).length;

    final blocks = <Widget>[
      Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (final range in ProgressRange.values)
            AppChip.choice(
              key: LearningProgressScreen.rangeKeyOf(range),
              label: range.label,
              selected: _range == range,
              onSelected: (_) => setState(() => _range = range),
            ),
        ],
      ),
      if (!progress.hasData)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: EmptyState(
            title: LearningProgressScreen.emptyTitle,
            message: LearningProgressScreen.emptyMessage,
          ),
        )
      else ...[
        _compareCard(progress),
        _trendCard(progress),
        if (mastery != null && subjectId != null) ...[
          SectionHeader(
            title: LearningProgressScreen.topicsTitle,
            actionLabel: LearningProgressScreen.viewAllLabel,
            onActionTap: () => context.push(Routes.topicMastery(subjectId)),
          ),
          for (final topic in mastery.topics.take(
            LearningProgressScreen.shownTopics,
          ))
            TopicMasteryBar(topic: topic),
        ],
      ],
      PlanRow(
        icon: AppIcons.bookOpen,
        title: LearningProgressScreen.recapTitleOf(recap),
        subtitle: LearningProgressScreen.recapSubtitle,
        onTap: () => context.push(Routes.weeklyRecap),
      ),
      PlanRow(
        icon: AppIcons.calendarDays,
        title: LearningProgressScreen.deadlinesTitle,
        subtitle: LearningProgressScreen.dueLineOf(due),
        onTap: () => context.push(Routes.deadlines),
      ),
    ];
    return ListView(
      padding: LearningProgressScreen._padding,
      children: [
        for (final (i, block) in blocks.indexed) ...[
          if (i > 0) const SizedBox(height: LearningProgressScreen._gap),
          block,
        ],
      ],
    );
  }

  BoxDecoration get _card => BoxDecoration(
    borderRadius: BorderRadius.circular(AppRadii.md),
    border: Border.all(color: AppColors.grey300),
  );

  Widget _cardTitle(String text) => Text(
    text,
    style: AppTypography.b3Bold.copyWith(color: context.colors.textPrimary),
  );

  Widget _compareCard(LearningProgress progress) {
    final colors = context.colors;
    Widget tile(String label, double score, {required bool now}) => Container(
      padding: const EdgeInsets.all(LearningProgressScreen._tilePadding),
      decoration: BoxDecoration(
        color: now ? AppColors.sage500 : AppColors.grey50,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: now ? null : Border.all(color: AppColors.grey300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.c2.copyWith(
              color: now ? AppColors.onFill : colors.textSecondary,
            ),
          ),
          Text(
            '${(score * 100).round()}%',
            style: AppTypography.h5.copyWith(
              color: now ? AppColors.onFill : colors.textPrimary,
            ),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: _card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cardTitle(
            LearningProgressScreen.compareTitleOf(progress.subjectName),
          ),
          const SizedBox(height: LearningProgressScreen._cardGap),
          Row(
            children: [
              Expanded(
                child: tile(
                  progress.startLabel,
                  progress.startScore,
                  now: false,
                ),
              ),
              const SizedBox(width: LearningProgressScreen._cardGap),
              Expanded(
                child: tile(
                  LearningProgressScreen.nowLabel,
                  progress.nowScore,
                  now: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: LearningProgressScreen._cardGap),
          Text(
            LearningProgressScreen.changeLineOf(progress),
            style: AppTypography.c1.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _trendCard(LearningProgress progress) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: _card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _cardTitle(LearningProgressScreen.trendTitle)),
              Text(
                progress.trendUnit,
                style: AppTypography.c1.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: LearningProgressScreen._cardGap),
          MasteryTrendChart(points: progress.trend),
        ],
      ),
    );
  }
}
