import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/clock.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_badge.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/learning_progress.dart';
import '../../../../data/models/planner.dart';
import '../../application/planner_providers.dart';

/// The last seven days in one card (v2 AP11, `/home/progress/recap`), from
/// AP9's "Weekly recap · Oct 3–9".
///
/// "Your week" with its days; study time, questions and accuracy tiles;
/// "Biggest improvement" and "You helped" cards when there is one; "Next
/// week" with the exam to get ready for ([nextWeekExamOf]) and "Plan my
/// week" (→ AP6). Pinned: "Share my recap" and its privacy note. Sharing
/// copies a plain-text recap to the clipboard and says so (the app has no
/// share sheet yet, GAP-67). A week without study shows "A quiet week" and
/// nothing to share.
///
/// The lo-fi kit maps to tokens (INC-93): heading H5 (drawn 24/700), days
/// B3, tiles Grey-50 radius 16 (drawn 14) padded 12 with S1 over C1, cards
/// white AppCards with a tiny neutral badge, S1 or S2 and C1 lines, "Next
/// week" a Grey-50 AppCard (S2, B3, the Large button), the note C1 (drawn
/// 11); content padded 20/16, 14 apart as drawn.
class WeeklyRecapScreen extends ConsumerStatefulWidget {
  const WeeklyRecapScreen({super.key});

  static const title = 'Weekly recap';
  static const heading = 'Your week';
  static const studyTimeLabel = 'Study time';
  static const questionsLabel = 'Questions';
  static const accuracyLabel = 'Accuracy';
  static const improvementLabel = 'Biggest improvement';
  static const helpedLabel = 'You helped';
  static const nextWeekTitle = 'Next week';
  static const planLabel = 'Plan my week';
  static const shareLabel = 'Share my recap';
  static const shareNote =
      'Shares your own progress only. No ranking or scores of others.';
  static const copiedNote =
      'Recap copied. Paste it in a chat or a post to share it.';
  static const quietTitle = 'A quiet week';
  static const quietMessage =
      "Answer a few questions or open a reviewer, and next week's recap "
      'fills in.';
  static const nothingNextWeek =
      'No exams this week. A short review each day keeps you ready.';

  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );
  static const _gap = 14.0;
  static const _tileGap = 10.0;
  static const _lineGap = 6.0;

  static String _percent(double share) => '${(share * 100).round()}%';

  /// "Oct 3 – Oct 9".
  static String rangeOf(WeeklyRecap recap) =>
      '${monthDay(recap.start)} – ${monthDay(recap.end)}';

  /// "Linked lists: 52% → 81%".
  static String improvementOf(RecapImprovement improvement) =>
      '${improvement.topic}: ${_percent(improvement.from)} → '
      '${_percent(improvement.to)}';

  /// "You fixed 9 mistakes from your mistake bank.", or null for none.
  static String? fixedOf(RecapImprovement improvement) =>
      improvement.mistakesFixed == 0
      ? null
      : 'You fixed ${countNoun(improvement.mistakesFixed, 'mistake')} from '
            'your mistake bank.';

  /// "12 classmates studied your DS Week 6 Reviewer".
  static String helpedTitleOf(RecapHelped helped) =>
      '${countNoun(helped.classmates, 'classmate')} studied your '
      '${helped.materialTitle}';

  /// "4 of them said it helped. 31 comments marked helpful.", leaving out
  /// the parts at zero; null when both are.
  static String? helpedLineOf(RecapHelped helped) {
    final parts = [
      if (helped.saidHelped > 0)
        helped.saidHelped == helped.classmates && helped.classmates > 1
            ? 'All of them said it helped.'
            : '${helped.saidHelped} of them said it helped.',
      if (helped.helpfulComments > 0)
        '${countNoun(helped.helpfulComments, 'comment')} marked helpful.',
    ];
    return parts.isEmpty ? null : parts.join(' ');
  }

  /// "DS Midterm on Tue, Oct 14 · 3 topics to review (Trees, Graphs,
  /// Hashing)", or "… · on track" with none to review.
  static String nextWeekLineOf(PlannedExam exam) {
    final topics = exam.topicsToReview;
    final when = '${exam.title} on ${weekdayMonthDay(exam.dueAt)}';
    if (topics.isEmpty) return '$when · on track';
    return '$when · ${countNoun(topics.length, 'topic')} to review '
        '(${topics.join(', ')})';
  }

  /// The text "Share my recap" copies: the student's own numbers only.
  static String shareTextOf(WeeklyRecap recap) {
    final improvement = recap.improvement;
    return [
      'My week on ClassMeet (${rangeOf(recap)}): '
          '${hoursMinutesOf(recap.studyMinutes)} of study, '
          '${countNoun(recap.questions, 'question')}, '
          '${_percent(recap.accuracy)} accuracy.',
      if (improvement != null)
        'Biggest improvement: ${improvement.topic}, '
            '${_percent(improvement.from)} → ${_percent(improvement.to)}.',
    ].join(' ');
  }

  @override
  ConsumerState<WeeklyRecapScreen> createState() => _WeeklyRecapScreenState();
}

class _WeeklyRecapScreenState extends ConsumerState<WeeklyRecapScreen> {
  var _copied = false;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.learningProgress);
    }
  }

  Future<void> _share(WeeklyRecap recap) async {
    await Clipboard.setData(
      ClipboardData(text: WeeklyRecapScreen.shareTextOf(recap)),
    );
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final view = ref.watch(weeklyRecapProvider);
    final recap = view.value;

    final Widget body;
    if (recap != null) {
      body = _recap(context, recap);
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: WeeklyRecapScreen._padding,
          child: ErrorState(onRetry: () => ref.invalidate(weeklyRecapProvider)),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }

    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final canShare = recap != null && recap.hasActivity;
    return Material(
      color: colors.surfaceWhite,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNavbarTop(title: WeeklyRecapScreen.title, onBack: _back),
            Expanded(child: body),
            if (canShare)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  WeeklyRecapScreen._padding.left,
                  0,
                  WeeklyRecapScreen._padding.right,
                  WeeklyRecapScreen._padding.bottom + bottomInset,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppButton(
                      label: WeeklyRecapScreen.shareLabel,
                      style: AppButtonStyle.outline,
                      expand: true,
                      onPressed: () => _share(recap),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _copied
                            ? WeeklyRecapScreen.copiedNote
                            : WeeklyRecapScreen.shareNote,
                        textAlign: TextAlign.center,
                        style: AppTypography.c1.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _recap(BuildContext context, WeeklyRecap recap) {
    final colors = context.colors;
    final now = ref.watch(clockProvider)();
    final items = ref.watch(plannerItemsProvider).value;
    final improvement = recap.improvement;
    final helped = recap.helped;

    final blocks = <Widget>[
      Text(
        WeeklyRecapScreen.heading,
        style: AppTypography.h5.copyWith(color: colors.textPrimary),
      ),
      Text(
        WeeklyRecapScreen.rangeOf(recap),
        style: AppTypography.b3.copyWith(color: colors.textSecondary),
      ),
      if (!recap.hasActivity)
        const EmptyState(
          title: WeeklyRecapScreen.quietTitle,
          message: WeeklyRecapScreen.quietMessage,
        )
      else ...[
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, (value, label)) in [
                (
                  hoursMinutesOf(recap.studyMinutes),
                  WeeklyRecapScreen.studyTimeLabel,
                ),
                ('${recap.questions}', WeeklyRecapScreen.questionsLabel),
                (
                  WeeklyRecapScreen._percent(recap.accuracy),
                  WeeklyRecapScreen.accuracyLabel,
                ),
              ].indexed) ...[
                if (i > 0) const SizedBox(width: WeeklyRecapScreen._tileGap),
                Expanded(
                  child: _StatTile(value: value, label: label),
                ),
              ],
            ],
          ),
        ),
        if (improvement != null)
          _NoteCard(
            label: WeeklyRecapScreen.improvementLabel,
            title: WeeklyRecapScreen.improvementOf(improvement),
            titleStyle: AppTypography.s1,
            line: WeeklyRecapScreen.fixedOf(improvement),
          ),
        if (helped != null)
          _NoteCard(
            label: WeeklyRecapScreen.helpedLabel,
            title: WeeklyRecapScreen.helpedTitleOf(helped),
            titleStyle: AppTypography.s2,
            line: WeeklyRecapScreen.helpedLineOf(helped),
          ),
      ],
      if (items != null) _nextWeek(context, nextWeekExamOf(items, now)),
    ];

    return ListView(
      padding: WeeklyRecapScreen._padding,
      children: [
        for (final (i, block) in blocks.indexed) ...[
          if (i > 0) const SizedBox(height: WeeklyRecapScreen._gap),
          block,
        ],
      ],
    );
  }

  Widget _nextWeek(BuildContext context, PlannedExam? exam) {
    final colors = context.colors;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            WeeklyRecapScreen.nextWeekTitle,
            style: AppTypography.s2.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            exam == null
                ? WeeklyRecapScreen.nothingNextWeek
                : WeeklyRecapScreen.nextWeekLineOf(exam),
            style: AppTypography.b3.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          AppButton(
            label: WeeklyRecapScreen.planLabel,
            expand: true,
            onPressed: () => context.push(Routes.studyPlan),
          ),
        ],
      ),
    );
  }
}

/// "3h 40m" over "Study time" on a Grey-50 tile.
class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label});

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
            style: AppTypography.c1.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// A white card: a badge label, a title and a line.
class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.label,
    required this.title,
    required this.titleStyle,
    this.line,
  });

  final String label;
  final String title;
  final TextStyle titleStyle;
  final String? line;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final line = this.line;
    return AppCard(
      color: AppColors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppBadge(label: label, tone: AppBadgeTone.neutral),
          const SizedBox(height: WeeklyRecapScreen._lineGap),
          Text(title, style: titleStyle.copyWith(color: colors.textPrimary)),
          if (line != null) ...[
            const SizedBox(height: WeeklyRecapScreen._lineGap),
            Text(
              line,
              style: AppTypography.c1.copyWith(color: colors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
