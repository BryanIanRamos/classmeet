import 'package:flutter/material.dart';

import '../../../../core/format/dates.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_avatar.dart';
import '../../../../core/widgets/display/app_badge.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/feedback/app_progress_bar.dart';
import '../../../../core/widgets/selection/app_checkbox.dart';
import '../../../../data/models/planner.dart';

/// A group project on AP12: "Library system (ITE 13)" with its due date,
/// the members, "Milestone 2 · 3 of 5 tasks" with the share done, and the
/// tasks with their assignees, each tickable ("Projects sync with your
/// group": any member may tick any task, GAP-67).
///
/// The frame lists three tasks of five; the card shows the last
/// [collapsedTasks] and a "Show all 5 tasks" link (Sage, as SectionHeader's)
/// for the rest (GAP-67).
/// The lo-fi kit maps to tokens (INC-93): a white AppCard (Grey-300,
/// radius 16, padding 16), title S2, the date a tiny neutral badge, members
/// tiny letter avatars (24, drawn 26 blank circles) overlapping by 8, the
/// line C1 with the share C1 bold, the DS progress bar, tasks B3 with the
/// assignee C2 Grey-500 beside small checkboxes (20, drawn 22).
class ProjectCard extends StatefulWidget {
  const ProjectCard({
    super.key,
    required this.project,
    required this.onTaskChanged,
    this.subjectName,
  });

  final PlannedProject project;

  /// "ITE 13", shown after the title when known.
  final String? subjectName;
  final void Function(ProjectTask task, bool done) onTaskChanged;

  static const collapsedTasks = 3;
  static const showFewerLabel = 'Show fewer tasks';
  static const _gap = 10.0;
  static const _avatarOverlap = 8.0;
  static const _avatarRing = 2.0;

  /// "Library system (ITE 13)".
  static String titleOf(PlannedProject project, String? subjectName) =>
      subjectName == null ? project.title : '${project.title} ($subjectName)';

  /// "Milestone 2 · 3 of 5 tasks".
  static String progressLineOf(PlannedProject project) =>
      '${project.milestone} · ${project.tasksDone} of '
      '${project.tasks.length} tasks';

  /// "Show all 5 tasks".
  static String showAllLabelOf(int count) => 'Show all $count tasks';

  /// The key of a task's row.
  static Key taskKeyOf(String taskId) => ValueKey('project-task-$taskId');

  @override
  State<ProjectCard> createState() => _ProjectCardState();
}

class _ProjectCardState extends State<ProjectCard> {
  var _expanded = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final project = widget.project;
    final tasks = project.tasks;
    final hidden = tasks.length > ProjectCard.collapsedTasks;
    final shown = _expanded || !hidden
        ? tasks
        : tasks.sublist(tasks.length - ProjectCard.collapsedTasks);
    final percent = '${(project.fraction * 100).round()}%';

    return AppCard(
      color: AppColors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ProjectCard.titleOf(project, widget.subjectName),
                  style: AppTypography.s2.copyWith(color: colors.textPrimary),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppBadge(
                label: monthDay(project.dueAt),
                tone: AppBadgeTone.neutral,
              ),
            ],
          ),
          if (project.members.isNotEmpty) ...[
            const SizedBox(height: ProjectCard._gap),
            Align(
              alignment: Alignment.centerLeft,
              child: _Members(names: project.members),
            ),
          ],
          const SizedBox(height: ProjectCard._gap),
          Row(
            children: [
              Expanded(
                child: Text(
                  ProjectCard.progressLineOf(project),
                  style: AppTypography.c1.copyWith(color: colors.textSecondary),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                percent,
                style: AppTypography.c1Bold.copyWith(color: colors.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: ProjectCard._gap),
          AppProgressBar(value: project.fraction),
          for (final task in shown) ...[
            const SizedBox(height: ProjectCard._gap),
            _TaskRow(
              key: ProjectCard.taskKeyOf(task.id),
              task: task,
              onChanged: (done) => widget.onTaskChanged(task, done),
            ),
          ],
          if (hidden) ...[
            const SizedBox(height: ProjectCard._gap),
            Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Text(
                    _expanded
                        ? ProjectCard.showFewerLabel
                        : ProjectCard.showAllLabelOf(tasks.length),
                    style: AppTypography.b3.copyWith(
                      color: colors.textSecondaryAccent,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The members as overlapping letter avatars, each ringed in white.
class _Members extends StatelessWidget {
  const _Members({required this.names});

  final List<String> names;

  @override
  Widget build(BuildContext context) {
    final size = AppAvatarSize.tiny.diameter + ProjectCard._avatarRing * 2;
    final step = size - ProjectCard._avatarOverlap;
    return Semantics(
      label: 'Members: ${names.join(', ')}',
      excludeSemantics: true,
      child: SizedBox(
        width: size + step * (names.length - 1),
        height: size,
        child: Stack(
          children: [
            for (final (i, name) in names.indexed)
              Positioned(
                left: step * i,
                child: Container(
                  padding: const EdgeInsets.all(ProjectCard._avatarRing),
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    shape: BoxShape.circle,
                  ),
                  child: AppAvatar.letter(
                    letter: name,
                    size: AppAvatarSize.tiny,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({super.key, required this.task, required this.onChanged});

  final ProjectTask task;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      checked: task.done,
      label: '${task.title}, ${task.assignee}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onChanged(!task.done),
        splashFactory: NoSplash.splashFactory,
        highlightColor: AppColors.grey50,
        child: Row(
          children: [
            AppCheckbox(
              value: task.done,
              size: AppCheckboxSize.small,
              onChanged: onChanged,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                task.title,
                style: AppTypography.b3.copyWith(color: colors.textPrimary),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              task.assignee,
              style: AppTypography.c2.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
