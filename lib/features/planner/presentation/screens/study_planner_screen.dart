import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/clock.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_item.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/planner.dart';
import '../../application/planner_providers.dart';
import '../planner_format.dart';
import '../widgets/plan_row.dart';
import '../widgets/planner_focus_card.dart';
import '../widgets/planner_week_strip.dart';

/// The study planner (v2 AP6, `/home/study-plan`): from Home's "View study
/// plan" (8).
///
/// The week strip (Monday to Sunday, today selected at first); the card of
/// the soonest major exam (INC-87) → its plan (AP8); the selected day's
/// tasks ("Today · 18 min": the ones still open; a past day: what was done;
/// a later day: the exam plans' sessions), each opening its tool
/// ([routeOfTask]); "Upcoming": the other exams ahead → their plans; and
/// "+ Add exam" (→ AP7) pinned at the bottom. The bar's action slot (empty
/// in AP6) opens Progress (AP9, INC-52).
///
/// AP6 draws a full week; a day without tasks, today with everything done
/// and a student with nothing planned are provisional (GAP-64). The lo-fi
/// kit maps to tokens (INC-90): content padded 20/16, 14 apart.
class StudyPlannerScreen extends ConsumerStatefulWidget {
  const StudyPlannerScreen({super.key});

  static const title = 'Study planner';
  static const upcomingTitle = 'Upcoming';
  static const addLabel = 'Add exam';
  static const progressLabel = 'Progress';
  static const emptyTitle = 'Nothing planned yet';
  static const emptyMessage =
      "Add an exam or quiz and we'll build your plan up to it.";
  static const restDayNote = 'Nothing planned for this day.';
  static const allDoneNote = 'All done for today. Nice work!';

  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );
  static const _gap = 14.0;

  @override
  ConsumerState<StudyPlannerScreen> createState() => _StudyPlannerScreenState();
}

class _StudyPlannerScreenState extends ConsumerState<StudyPlannerScreen> {
  DateTime? _selected;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  void _open(String route) {
    if (isTabRoute(route)) {
      context.go(route);
    } else {
      context.push(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final now = ref.watch(clockProvider)();
    final today = DateTime(now.year, now.month, now.day);
    final selected = _selected ?? today;
    final weekProvider = plannerWeekProvider(mondayOf(selected));
    final weekView = ref.watch(weekProvider);
    final itemsView = ref.watch(plannerItemsProvider);
    final week = weekView.value;
    final items = itemsView.value;

    final Widget body;
    if (week != null && items != null) {
      body = _content(week, items, now, today, selected);
    } else if ((weekView.hasError && !weekView.isLoading) ||
        (itemsView.hasError && !itemsView.isLoading)) {
      body = Center(
        child: SingleChildScrollView(
          padding: StudyPlannerScreen._padding,
          child: ErrorState(
            onRetry: () => ref
              ..invalidate(weekProvider)
              ..invalidate(plannerItemsProvider),
          ),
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
            AppNavbarTop(
              title: StudyPlannerScreen.title,
              onBack: _back,
              trailing: [
                AppNavbarItem.icon(
                  icon: AppIcons.chartNoAxesColumnIncreasing,
                  semanticLabel: StudyPlannerScreen.progressLabel,
                  onTap: () => context.push(Routes.learningProgress),
                ),
              ],
            ),
            Expanded(child: body),
            Padding(
              padding: EdgeInsets.fromLTRB(
                StudyPlannerScreen._padding.left,
                0,
                StudyPlannerScreen._padding.right,
                StudyPlannerScreen._padding.bottom + bottomInset,
              ),
              child: AppButton(
                label: StudyPlannerScreen.addLabel,
                leadingIcon: AppIcons.plus,
                expand: true,
                onPressed: () => context.push(Routes.addExam),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(
    List<PlanDay> week,
    List<PlannerItem> items,
    DateTime now,
    DateTime today,
    DateTime selected,
  ) {
    final colors = context.colors;
    final focus = focusExamOf(items, now);
    final upcoming = upcomingExamsOf(items, focus, now);
    final day = week.firstWhere(
      (d) => sameDay(d.date, selected),
      orElse: () => PlanDay(date: selected),
    );
    final isToday = sameDay(day.date, today);
    final tasks = isToday ? day.openTasks : day.tasks;
    final nothingPlanned = items.isEmpty && week.every((d) => d.tasks.isEmpty);
    final note = AppTypography.b3.copyWith(color: colors.textSecondary);

    final blocks = <Widget>[
      PlannerWeekStrip(
        days: week,
        selected: selected,
        today: today,
        onSelected: (day) => setState(() => _selected = day),
      ),
      if (focus != null)
        PlannerFocusCard(
          exam: focus,
          now: now,
          onTap: () => context.push(Routes.examPlan(focus.id)),
        ),
      if (nothingPlanned)
        const Padding(
          padding: EdgeInsets.only(top: AppSpacing.xl),
          child: EmptyState(
            title: StudyPlannerScreen.emptyTitle,
            message: StudyPlannerScreen.emptyMessage,
          ),
        )
      else ...[
        SectionHeader(title: dayHeadingOf(day, now)),
        if (tasks.isEmpty)
          Text(
            isToday && day.tasks.isNotEmpty
                ? StudyPlannerScreen.allDoneNote
                : StudyPlannerScreen.restDayNote,
            style: note,
          )
        else
          for (final task in tasks)
            PlanRow(
              icon: task.done ? AppIcons.check : AppIcons.bookOpen,
              title: task.title,
              subtitle: taskSubtitleOf(task),
              onTap: () => _open(routeOfTask(task)),
            ),
        if (upcoming.isNotEmpty) ...[
          const SectionHeader(title: StudyPlannerScreen.upcomingTitle),
          for (final exam in upcoming)
            PlanRow(
              icon: AppIcons.check,
              title: exam.title,
              subtitle: fullWeekdayMonthDay(exam.dueAt),
              onTap: () => context.push(Routes.examPlan(exam.id)),
            ),
        ],
      ],
    ];
    return ListView(
      padding: StudyPlannerScreen._padding,
      children: [
        for (final (i, block) in blocks.indexed) ...[
          if (i > 0) const SizedBox(height: StudyPlannerScreen._gap),
          block,
        ],
      ],
    );
  }
}
