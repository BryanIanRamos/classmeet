import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/clock.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../data/models/planner.dart';
import '../../../../data/providers.dart';
import '../../../../data/repositories/repository_exception.dart';
import '../../application/planner_providers.dart';
import '../widgets/deadline_row.dart';
import '../widgets/project_card.dart';

/// The planner's items in one list (v2 AP12, `/home/deadlines`), from AP9's
/// "Deadlines and projects".
///
/// Chips filter All / Exams / Projects / Tasks. "This week" lists the
/// tasks and exams due in the next seven days ([DeadlineRow]); "Group
/// project" the projects ([ProjectCard]); then, not drawn (GAP-67),
/// "Overdue" (open tasks already due, first) and "Later" (after this week,
/// last). Ticking a task or a project task shows at once and is saved; a
/// failed save unticks it under an error alert. Pinned: "Add deadline" (→
/// AP7: only exams can be added, GAP-67) and the reminder note.
///
/// The lo-fi kit maps to tokens (INC-93): chips `AppChip.choice` outline,
/// section labels B4 semibold Grey-500 (drawn 13/600), the note C1 (drawn
/// 11), the Large button (48, drawn 50); content padded 20/16, 12 apart.
class DeadlinesScreen extends ConsumerStatefulWidget {
  const DeadlinesScreen({super.key});

  static const title = 'Deadlines';
  static const allLabel = 'All';
  static const overdueTitle = 'Overdue';
  static const thisWeekTitle = 'This week';
  static const laterTitle = 'Later';
  static const addLabel = 'Add deadline';
  static const note =
      'Reminders 3 days and 1 day before. Projects sync with your group.';
  static const emptyTitle = 'No deadlines yet';
  static const emptyMessage =
      'Add an exam or quiz, and its plan and reminders follow.';
  static const failedTitle = "Couldn't update the task";
  static const failedMessage = 'Check your connection and try again.';

  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );
  static const _gap = AppSpacing.sm;

  /// The key of a filter chip; null is "All".
  static Key filterKeyOf(PlannerKind? kind) =>
      ValueKey('deadline-filter-${kind?.name ?? 'all'}');

  /// The key of an item's row or card.
  static Key itemKeyOf(String itemId) => ValueKey('deadline-$itemId');

  /// "Group project", "Group projects".
  static String projectsTitleOf(int count) =>
      count == 1 ? 'Group project' : 'Group projects';

  /// "No exams ahead" when a filter leaves nothing.
  static String noneOf(PlannerKind kind) =>
      'No ${kind.label.toLowerCase()} ahead';

  /// [items] sorted into the screen's groups at [now], keeping only [kind]
  /// when given: open tasks already due, tasks and exams due before the
  /// seventh day from today, the projects not yet due or not finished, and
  /// the tasks and exams after this week. Passed exams and done past tasks
  /// are left out.
  static ({
    List<PlannedTask> overdue,
    List<PlannerItem> thisWeek,
    List<PlannedProject> projects,
    List<PlannerItem> later,
  })
  groupsOf(List<PlannerItem> items, DateTime now, {PlannerKind? kind}) {
    final weekEnd = DateTime(now.year, now.month, now.day + 7);
    final overdue = <PlannedTask>[];
    final thisWeek = <PlannerItem>[];
    final projects = <PlannedProject>[];
    final later = <PlannerItem>[];
    for (final item in items) {
      if (kind != null && item.kind != kind) continue;
      final past = item.dueAt.isBefore(now);
      switch (item) {
        case final PlannedProject project:
          if (!past || project.tasksDone < project.tasks.length) {
            projects.add(project);
          }
        case final PlannedTask task when past:
          if (!task.done) overdue.add(task);
        case PlannedExam() when past:
          break;
        case _ when item.dueAt.isBefore(weekEnd):
          thisWeek.add(item);
        case _:
          later.add(item);
      }
    }
    return (
      overdue: overdue,
      thisWeek: thisWeek,
      projects: projects,
      later: later,
    );
  }

  @override
  ConsumerState<DeadlinesScreen> createState() => _DeadlinesScreenState();
}

class _DeadlinesScreenState extends ConsumerState<DeadlinesScreen> {
  PlannerKind? _kind;
  var _failed = false;

  /// Ticks not yet seen in the items: task id, or "project/task".
  final _ticks = <String, bool>{};

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.learningProgress);
    }
  }

  Future<void> _tick(
    String key,
    bool done,
    Future<Object> Function() save,
  ) async {
    setState(() {
      _ticks[key] = done;
      _failed = false;
    });
    try {
      await save();
      if (mounted) ref.invalidate(plannerItemsProvider);
    } on RepositoryException {
      if (!mounted) return;
      setState(() {
        _ticks.remove(key);
        _failed = true;
      });
    }
  }

  void _tickTask(PlannedTask task, bool done) => _tick(
    task.id,
    done,
    () =>
        ref.read(studyPlanRepositoryProvider).setTaskDone(task.id, done: done),
  );

  void _tickProjectTask(PlannedProject project, ProjectTask task, bool done) =>
      _tick(
        '${project.id}/${task.id}',
        done,
        () => ref
            .read(studyPlanRepositoryProvider)
            .setProjectTaskDone(project.id, task.id, done: done),
      );

  /// [item] with the ticks still on their way applied.
  PlannerItem _ticked(PlannerItem item) => switch (item) {
    final PlannedTask task when _ticks.containsKey(task.id) => task.copyWith(
      done: _ticks[task.id],
    ),
    final PlannedProject project => project.copyWith(
      tasks: [
        for (final t in project.tasks)
          t.copyWith(done: _ticks['${project.id}/${t.id}'] ?? t.done),
      ],
    ),
    _ => item,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final view = ref.watch(plannerItemsProvider);
    final items = view.value;

    final Widget body;
    if (items != null) {
      body = _list(context, [for (final item in items) _ticked(item)]);
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: DeadlinesScreen._padding,
          child: ErrorState(
            onRetry: () => ref.invalidate(plannerItemsProvider),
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
            AppNavbarTop(title: DeadlinesScreen.title, onBack: _back),
            Expanded(child: body),
            Padding(
              padding: EdgeInsets.fromLTRB(
                DeadlinesScreen._padding.left,
                0,
                DeadlinesScreen._padding.right,
                DeadlinesScreen._padding.bottom + bottomInset,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppButton(
                    label: DeadlinesScreen.addLabel,
                    expand: true,
                    onPressed: () => context.push(Routes.addExam),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    DeadlinesScreen.note,
                    textAlign: TextAlign.center,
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
    );
  }

  Widget _list(BuildContext context, List<PlannerItem> items) {
    final now = ref.watch(clockProvider)();
    final subjects = ref.watch(planSubjectsProvider).value ?? const [];
    final groups = DeadlinesScreen.groupsOf(items, now, kind: _kind);
    final kind = _kind;

    String? subjectOf(String? id) {
      for (final s in subjects) {
        if (s.id == id) return s.shortName;
      }
      return null;
    }

    Widget rowOf(PlannerItem item) => switch (item) {
      final PlannedTask task => DeadlineRow.task(
        key: DeadlinesScreen.itemKeyOf(task.id),
        task: task,
        onChanged: (done) => _tickTask(task, done),
      ),
      final PlannedExam exam => DeadlineRow.exam(
        key: DeadlinesScreen.itemKeyOf(exam.id),
        exam: exam,
        onTap: () => context.push(Routes.examPlan(exam.id)),
      ),
      final PlannedProject project => ProjectCard(
        key: DeadlinesScreen.itemKeyOf(project.id),
        project: project,
        subjectName: subjectOf(project.subjectId),
        onTaskChanged: (task, done) => _tickProjectTask(project, task, done),
      ),
    };

    final sections = <(String, List<PlannerItem>)>[
      (DeadlinesScreen.overdueTitle, groups.overdue),
      (DeadlinesScreen.thisWeekTitle, groups.thisWeek),
      (
        DeadlinesScreen.projectsTitleOf(groups.projects.length),
        groups.projects,
      ),
      (DeadlinesScreen.laterTitle, groups.later),
    ];
    final empty = sections.every((s) => s.$2.isEmpty);

    final blocks = <Widget>[
      Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (final k in <PlannerKind?>[null, ...PlannerKind.values])
            AppChip.choice(
              key: DeadlinesScreen.filterKeyOf(k),
              label: k?.label ?? DeadlinesScreen.allLabel,
              selected: _kind == k,
              onSelected: (_) => setState(() => _kind = k),
            ),
        ],
      ),
      if (_failed)
        AppAlert(
          title: DeadlinesScreen.failedTitle,
          message: DeadlinesScreen.failedMessage,
          tone: AppAlertTone.error,
          onClose: () => setState(() => _failed = false),
        ),
      if (empty)
        EmptyState(
          title: kind == null
              ? DeadlinesScreen.emptyTitle
              : DeadlinesScreen.noneOf(kind),
          message: kind == null ? DeadlinesScreen.emptyMessage : null,
        ),
      for (final (title, list) in sections)
        if (list.isNotEmpty) ...[
          Text(
            title,
            style: AppTypography.b4.copyWith(
              color: context.colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          for (final item in list) rowOf(item),
        ],
    ];

    return ListView(
      padding: DeadlinesScreen._padding,
      children: [
        for (final (i, block) in blocks.indexed) ...[
          if (i > 0) const SizedBox(height: DeadlinesScreen._gap),
          block,
        ],
      ],
    );
  }
}
