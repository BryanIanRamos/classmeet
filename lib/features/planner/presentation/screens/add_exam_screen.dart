import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/clock.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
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
import '../../../../core/widgets/selection/app_toggle_row.dart';
import '../../../../data/models/planner.dart';
import '../../application/add_exam_controller.dart';
import '../widgets/planner_picker_field.dart';

/// Add exam or quiz (v2 AP7, `/home/study-plan/add`): from "+ Add exam" on
/// the planner (AP6) and "Add deadline" (AP12).
///
/// "What's coming up?": the type (one of five), the subject (one), the day
/// and time (system pickers), the topics covered (any, all chosen when the
/// subject changes) with the note, and "Remind me" (any of four) with the
/// daily study nudge. "Save and build my plan" (pinned) saves the exam and
/// replaces this screen with its plan (AP8), so Back from there returns
/// here's caller. It stays off until a topic is chosen and the time is
/// ahead; the field and a line say why.
///
/// AP7 draws the filled form; the start values follow it ([AddExamState]).
/// A time already gone, no topic, a failed save and a student without
/// subjects are provisional (GAP-64). The lo-fi kit maps to tokens
/// (INC-90): heading H5 (drawn 20/700), labels B4 semibold Grey-500 (12/600),
/// chips the DS outline chips (36), single choices `AppChip.choice`, multiple
/// `AppChip.filter` (filled, no check, as drawn), fields [PlannerPickerField]
/// (48, drawn 52), the reminders card radius 16 (drawn 14), the nudge an
/// `AppToggleRow` (medium: B4 over C1, drawn 13/600 over 11).
class AddExamScreen extends ConsumerWidget {
  const AddExamScreen({super.key});

  static const title = 'Add exam or quiz';
  static const heading = "What's coming up?";
  static const typeLabel = 'Type';
  static const subjectLabel = 'Subject';
  static const dateLabel = 'Date and time';
  static const topicsLabel = 'Topics covered';
  static const remindTitle = 'Remind me';
  static const nudgeTitle = 'Daily study nudge';
  static const saveLabel = 'Save and build my plan';
  static const pastTimeNote = 'Pick a time that is still ahead.';
  static const noTopicNote = 'Pick at least one topic.';
  static const failedTitle = "Couldn't save your exam";
  static const failedMessage = 'Check your connection and try again.';
  static const noSubjectsTitle = 'No subjects yet';
  static const noSubjectsMessage =
      'Join a class or add a reviewer, then plan for its exams here.';

  static const dateFieldKey = ValueKey('add-exam-date');
  static const timeFieldKey = ValueKey('add-exam-time');

  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );
  static const _gap = 14.0;
  static const _labelGap = 6.0;
  static const _chipGap = AppSpacing.xs;
  static const _fieldGap = 10.0;
  static const _cardPadding = 14.0;

  /// "From your Data Structures reviewers. Readiness is measured on these
  /// topics."
  static String topicsNoteOf(PlanSubject subject) =>
      'From your ${subject.name} reviewers. Readiness is measured on these '
      'topics.';

  /// "A short session every day at 7:00 PM".
  static String get nudgeCaption =>
      'A short session every day at '
      '${clockTime(DateTime(2000, 1, 1, dailyNudgeTime.hour, dailyNudgeTime.minute))}';

  static Key typeKeyOf(ExamType type) => ValueKey('add-exam-type-${type.name}');
  static Key subjectKeyOf(String id) => ValueKey('add-exam-subject-$id');
  static Key topicKeyOf(String topic) => ValueKey('add-exam-topic-$topic');
  static Key reminderKeyOf(ExamReminder reminder) =>
      ValueKey('add-exam-reminder-${reminder.name}');

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.studyPlan);
    }
  }

  Future<void> _pickDate(
    BuildContext context,
    WidgetRef ref,
    AddExamState form,
    DateTime now,
  ) async {
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: form.date.isBefore(today) ? today : form.date,
      firstDate: today,
      lastDate: DateTime(today.year + 1, today.month, today.day),
    );
    if (picked != null) {
      ref.read(addExamControllerProvider.notifier).setDate(picked);
    }
  }

  Future<void> _pickTime(
    BuildContext context,
    WidgetRef ref,
    AddExamState form,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: form.time.hour, minute: form.time.minute),
    );
    if (picked != null) {
      ref
          .read(addExamControllerProvider.notifier)
          .setTime(picked.hour, picked.minute);
    }
  }

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final exam = await ref.read(addExamControllerProvider.notifier).save();
    if (exam != null && context.mounted) {
      context.pushReplacement(Routes.examPlan(exam.id));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final now = ref.watch(clockProvider)();
    final view = ref.watch(addExamControllerProvider);
    final form = view.value;

    final Widget body;
    if (form != null) {
      body = form.subjects.isEmpty
          ? const Center(
              child: SingleChildScrollView(
                padding: _padding,
                child: EmptyState(
                  title: noSubjectsTitle,
                  message: noSubjectsMessage,
                ),
              ),
            )
          : _form(context, ref, form, now);
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: _padding,
          child: ErrorState(
            onRetry: () => ref.invalidate(addExamControllerProvider),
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
                label: saveLabel,
                expand: true,
                onPressed: form != null && form.canSave(now)
                    ? () => _save(context, ref)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _form(
    BuildContext context,
    WidgetRef ref,
    AddExamState form,
    DateTime now,
  ) {
    final colors = context.colors;
    final controller = ref.read(addExamControllerProvider.notifier);
    final subject = form.subject;
    final caption = AppTypography.c1.copyWith(color: colors.textSecondary);
    final error = AppTypography.c1.copyWith(color: AppColors.ember500);
    final ahead = form.isAhead(now);

    Widget group(String label, List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: AppTypography.b4.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: _labelGap),
        ...children,
      ],
    );

    Widget chips(List<Widget> chips) =>
        Wrap(spacing: _chipGap, runSpacing: _chipGap, children: chips);

    final blocks = <Widget>[
      if (form.failed)
        AppAlert(
          title: failedTitle,
          message: failedMessage,
          tone: AppAlertTone.error,
          onClose: controller.dismissFailure,
        ),
      Text(
        heading,
        style: AppTypography.h5.copyWith(color: colors.textPrimary),
      ),
      group(typeLabel, [
        chips([
          for (final type in ExamType.values)
            AppChip.choice(
              key: typeKeyOf(type),
              label: type.label,
              selected: form.type == type,
              onSelected: (_) => controller.setType(type),
            ),
        ]),
      ]),
      group(subjectLabel, [
        chips([
          for (final s in form.subjects)
            AppChip.choice(
              key: subjectKeyOf(s.id),
              label: s.name,
              selected: form.subjectId == s.id,
              onSelected: (_) => controller.setSubject(s.id),
            ),
        ]),
      ]),
      group(dateLabel, [
        Row(
          children: [
            Expanded(
              child: PlannerPickerField(
                key: dateFieldKey,
                value: weekdayMonthDayYear(form.date),
                icon: AppIcons.calendarDays,
                semanticLabel: 'Date',
                error: !ahead,
                onTap: () => _pickDate(context, ref, form, now),
              ),
            ),
            const SizedBox(width: _fieldGap),
            Expanded(
              child: PlannerPickerField(
                key: timeFieldKey,
                value: clockTime(form.startsAt),
                icon: AppIcons.clock7,
                semanticLabel: 'Time',
                error: !ahead,
                onTap: () => _pickTime(context, ref, form),
              ),
            ),
          ],
        ),
        if (!ahead) ...[
          const SizedBox(height: _labelGap),
          Text(pastTimeNote, style: error),
        ],
      ]),
      if (subject != null)
        group(topicsLabel, [
          chips([
            for (final topic in subject.topics)
              AppChip.filter(
                key: topicKeyOf(topic),
                label: topic,
                selected: form.topics.contains(topic),
                onSelected: (_) => controller.toggleTopic(topic),
              ),
          ]),
          const SizedBox(height: _labelGap),
          if (form.topics.isEmpty)
            Text(noTopicNote, style: error)
          else
            Text(topicsNoteOf(subject), style: caption),
        ]),
      Container(
        padding: const EdgeInsets.all(_cardPadding),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.grey300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              remindTitle,
              style: AppTypography.b3Bold.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: _fieldGap),
            chips([
              for (final reminder in ExamReminder.values)
                AppChip.filter(
                  key: reminderKeyOf(reminder),
                  label: reminder.label,
                  selected: form.reminders.contains(reminder),
                  onSelected: (_) => controller.toggleReminder(reminder),
                ),
            ]),
            const SizedBox(height: _fieldGap),
            AppToggleRow(
              title: nudgeTitle,
              caption: nudgeCaption,
              value: form.dailyNudge,
              onChanged: controller.setDailyNudge,
              size: AppToggleRowSize.medium,
            ),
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
