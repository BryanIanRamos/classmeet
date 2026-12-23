import 'package:flutter/material.dart';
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
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/app_progress_bar.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/planner.dart';
import '../../application/planner_providers.dart';
import '../widgets/plan_session_row.dart';
import '../widgets/planner_focus_card.dart';

/// One exam's plan and reminders (v2 AP8, `/home/study-plan/exam/:examId`):
/// after "Save and build my plan" (AP7), from the planner's exam card and
/// "Upcoming" (AP6), and AP12's "Review".
///
/// The countdown ("5 days", "until your Data Structures midterm · Tue, Oct
/// 14, 8:00 AM"); "Readiness now" with its bar and the goal line; "Daily
/// plan": one [PlanSessionRow] a day, the next one outlined; "Reminders
/// set": the nudge and each reminder still ahead; and "Start today's
/// session" (pinned; → the Study tab, as the prototype's 92).
///
/// AP8 draws a plan five days out with reminders. Exam day, a passed exam,
/// no sessions and no reminders are provisional (GAP-65). The reminders are
/// listed, not yet scheduled on the device (GAP-65). The lo-fi kit maps to
/// tokens (INC-91): countdown H2 (drawn 40/700), caption C1, card titles B4
/// semibold and B3 bold, values S2, lines C1; cards radius 16 (drawn 14/16),
/// padding 14; content padded 20/16, 12 apart.
class ExamPlanScreen extends ConsumerWidget {
  const ExamPlanScreen({super.key, required this.examId});

  final String examId;

  static const title = 'Your plan';
  static const readinessTitle = 'Readiness now';
  static const dailyPlanTitle = 'Daily plan';
  static const remindersTitle = 'Reminders set';
  static const startLabel = "Start today's session";
  static const noSessionsNote =
      'Your exam is almost here. Go over your weakest topics today.';
  static const noRemindersNote = 'No reminders for this exam.';

  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );
  static const _gap = AppSpacing.sm;
  static const _cardPadding = 14.0;
  static const _cardGap = AppSpacing.xs;
  static const _lineGap = 6.0;
  static const _sessionGap = AppSpacing.xs;

  /// "5 days", "1 day", "Today", or "Done" once the day is gone.
  static String countdownOf(PlannedExam exam, DateTime now) {
    final days = daysUntil(exam.dueAt, now);
    if (days < 0) return 'Done';
    if (days == 0) return 'Today';
    return countNoun(days, 'day');
  }

  /// "until your Data Structures midterm · Tue, Oct 14, 8:00 AM"; on exam
  /// day "your Data Structures midterm · 8:00 AM".
  static String captionOf(PlannedExam exam, String subjectName, DateTime now) {
    final what = 'your $subjectName ${exam.type.label.toLowerCase()}';
    final days = daysUntil(exam.dueAt, now);
    if (days < 0) return '$what · ${weekdayMonthDay(exam.dueAt)}';
    if (days == 0) return '$what · ${clockTime(exam.dueAt)}';
    return 'until $what · ${weekdayMonthDay(exam.dueAt)}, '
        '${clockTime(exam.dueAt)}';
  }

  /// "Goal: 80% by Mon, Oct 13. Based on your quiz results in the 5 topics."
  static String goalLineOf(PlannedExam exam) =>
      'Goal: ${PlannerFocusCard.percentOf(PlannedExam.readinessGoal)} by '
      '${weekdayMonthDay(exam.goalBy)}. Based on your quiz results in the '
      '${countNoun(exam.topics.length, 'topic')}.';

  /// "Every day at 7:00 PM · daily nudge", then each reminder still ahead
  /// of [now]: "Sat, Oct 11 · 3 days before", "Tue, Oct 14, 6:30 AM ·
  /// morning of".
  static List<String> reminderLinesOf(PlannedExam exam, DateTime now) => [
    if (exam.dailyNudge)
      'Every day at '
          '${clockTime(DateTime(2000, 1, 1, dailyNudgeTime.hour, dailyNudgeTime.minute))}'
          ' · daily nudge',
    for (final (:reminder, :at) in exam.reminderSchedule)
      if (at.isAfter(now))
        '${weekdayMonthDay(at)}'
            '${reminder.showsTime ? ', ${clockTime(at)}' : ''}'
            ' · ${reminder.label.toLowerCase()}',
  ];

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.studyPlan);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final now = ref.watch(clockProvider)();
    final provider = examPlanProvider(examId);
    final view = ref.watch(provider);
    final data = view.value;

    final Widget body;
    if (data != null) {
      body = _plan(context, data.plan, data.subject, now);
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: _padding,
          child: ErrorState(onRetry: () => ref.invalidate(provider)),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }

    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Material(
      color: colors.surfaceWhite,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNavbarTop(title: title, onBack: () => _back(context)),
            Expanded(child: body),
            Padding(
              padding: EdgeInsets.fromLTRB(
                _padding.left,
                0,
                _padding.right,
                _padding.bottom + bottomInset,
              ),
              child: AppButton(
                label: startLabel,
                expand: true,
                onPressed: data == null ? null : () => context.go(Routes.study),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _plan(
    BuildContext context,
    ExamPlan plan,
    PlanSubject? subject,
    DateTime now,
  ) {
    final colors = context.colors;
    final exam = plan.exam;
    final line = AppTypography.c1.copyWith(color: colors.textSecondary);
    final reminders = reminderLinesOf(exam, now);
    final next = plan.sessions.indexWhere(
      (s) => !s.day.isBefore(DateTime(now.year, now.month, now.day)),
    );

    final blocks = <Widget>[
      Column(
        children: [
          Text(
            countdownOf(exam, now),
            textAlign: TextAlign.center,
            style: AppTypography.h2.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            captionOf(exam, subject?.name ?? exam.title, now),
            textAlign: TextAlign.center,
            style: line,
          ),
        ],
      ),
      Container(
        padding: const EdgeInsets.all(_cardPadding),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.grey300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    readinessTitle,
                    style: AppTypography.b4.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  PlannerFocusCard.percentOf(exam.readiness),
                  style: AppTypography.s2.copyWith(color: colors.textPrimary),
                ),
              ],
            ),
            const SizedBox(height: _cardGap),
            AppProgressBar(value: exam.readiness),
            const SizedBox(height: _cardGap),
            Text(goalLineOf(exam), style: line),
          ],
        ),
      ),
      Text(
        dailyPlanTitle,
        style: AppTypography.b4.copyWith(
          color: colors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
      if (plan.sessions.isEmpty)
        Text(
          noSessionsNote,
          style: AppTypography.b3.copyWith(color: colors.textSecondary),
        )
      else
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, session) in plan.sessions.indexed) ...[
              if (i > 0) const SizedBox(height: _sessionGap),
              PlanSessionRow(session: session, next: i == next),
            ],
          ],
        ),
      Container(
        padding: const EdgeInsets.all(_cardPadding),
        decoration: BoxDecoration(
          color: AppColors.grey50,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.grey300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              remindersTitle,
              style: AppTypography.b3Bold.copyWith(color: colors.textPrimary),
            ),
            for (final reminder
                in reminders.isEmpty ? const [noRemindersNote] : reminders) ...[
              const SizedBox(height: _lineGap),
              Text(reminder, style: line),
            ],
          ],
        ),
      ),
    ];
    return ListView(
      padding: _padding,
      children: [
        for (final (i, block) in blocks.indexed) ...[
          if (i > 0) const SizedBox(height: _gap),
          block,
        ],
      ],
    );
  }
}
