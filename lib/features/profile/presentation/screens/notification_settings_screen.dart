import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../core/widgets/selection/app_toggle_row.dart';
import '../../../../data/models/onboarding_prefs.dart';
import '../../application/study_prefs_controller.dart';
import '../widgets/settings_page.dart';
import 'settings_screen.dart';

/// Settings → Notifications (GAP-74, `/profile/settings/notifications`, no
/// frame): the study reminders of the routine (99). A toggle turns them on
/// (asking to notify first) or off; while on, chips pick the time ("7 PM ·
/// Evening") and how often. Each change saves at once and reschedules the
/// reminders; a failed save puts the old choice back with an alert.
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  static const title = 'Notifications';
  static const remindersTitle = 'Study reminders';
  static const remindersLine = 'A nudge to keep your streak going.';
  static const timeTitle = 'Time';
  static const frequencyTitle = 'How often';
  static const toggleKey = Key('notifications-reminders');

  /// "Evening · 7 PM".
  static String timeLabelOf(ReminderTime time) =>
      '${time.label} · ${SettingsScreen.hourOf(time)}';

  static Key timeKeyOf(ReminderTime time) => ValueKey('reminder-time-$time');
  static Key frequencyKeyOf(StudyFrequency frequency) =>
      ValueKey('reminder-frequency-$frequency');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editor = ref.read(studyPrefsProvider.notifier);
    return SettingsPage<StudyPrefsState>(
      title: title,
      view: ref.watch(studyPrefsProvider),
      onRetry: () => ref.invalidate(studyPrefsProvider),
      content: (state) {
        final prefs = state.prefs;
        final failure = state.failure;
        Widget chips<T>(
          List<T> values,
          T? chosen,
          String Function(T) label,
          Key Function(T) key,
          void Function(T) pick,
        ) => Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final value in values)
              AppChip.choice(
                key: key(value),
                label: label(value),
                selected: value == chosen,
                onSelected: (_) => pick(value),
                style: AppChipStyle.neutral,
              ),
          ],
        );
        return [
          AppToggleRow(
            key: toggleKey,
            title: remindersTitle,
            caption: remindersLine,
            value: state.remindersOn,
            onChanged: (on) => editor.setReminders(on: on),
          ),
          if (state.remindersOn) ...[
            const SizedBox(height: AppSpacing.lg),
            const SettingsGroupTitle(title: timeTitle),
            chips(
              ReminderTime.values,
              prefs.reminderTime,
              timeLabelOf,
              timeKeyOf,
              editor.setTime,
            ),
            const SizedBox(height: AppSpacing.lg),
            const SettingsGroupTitle(title: frequencyTitle),
            chips(
              StudyFrequency.values,
              prefs.frequency,
              (f) => f.label,
              frequencyKeyOf,
              editor.setFrequency,
            ),
          ],
          if (failure != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppAlert(
              title: failure,
              tone: AppAlertTone.error,
              onClose: editor.dismissFailure,
            ),
          ],
        ];
      },
    );
  }
}
