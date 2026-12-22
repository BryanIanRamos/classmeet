import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/device/study_reminders.dart';
import '../../../data/models/onboarding_prefs.dart';
import '../../../data/providers.dart';
import 'profile_providers.dart';

/// The Language and Notifications settings (GAP-74): the student's
/// onboarding choices as stored, a save under way, and what failed.
final class StudyPrefsState {
  const StudyPrefsState({required this.prefs, this.failure});

  final OnboardingPrefs prefs;

  /// What didn't save or couldn't be set up, for an alert; null when
  /// nothing failed.
  final String? failure;

  /// Whether the study reminders are on (a time is needed too).
  bool get remindersOn => prefs.studyReminders && prefs.reminderTime != null;
}

/// Changes the explanation language and the study reminders from Settings.
/// Each change is saved at once and shows straight away; a failed save puts
/// the old choice back and says so. Reminders are scheduled (or cancelled)
/// on the device after a save, as at the end of onboarding.
class StudyPrefsController extends AsyncNotifier<StudyPrefsState> {
  static const saveFailed = "That didn't save. Try again.";
  static const notAllowed =
      "ClassMeet can't send notifications. Allow them in your phone's "
      'settings, then turn reminders on again.';

  /// The routine reminders start with when none was picked in onboarding.
  static const defaultTime = ReminderTime.evening;
  static const defaultFrequency = StudyFrequency.everyDay;

  @override
  Future<StudyPrefsState> build() async => StudyPrefsState(
    prefs: await ref.watch(profileRepositoryProvider).fetchOnboardingPrefs(),
  );

  void setLanguage(LearningLanguage language) =>
      _save((p) => p.copyWith(language: language));

  /// Turns the reminders on (asking to notify first) or off.
  Future<void> setReminders({required bool on}) async {
    final current = state.value;
    if (current == null) return;
    if (on && !await _allowed()) {
      if (ref.mounted) {
        state = AsyncData(
          StudyPrefsState(prefs: current.prefs, failure: notAllowed),
        );
      }
      return;
    }
    await _save(
      (p) => p.copyWith(
        studyReminders: on,
        reminderTime: p.reminderTime ?? defaultTime,
        frequency: p.frequency ?? defaultFrequency,
      ),
    );
  }

  void setTime(ReminderTime time) =>
      _save((p) => p.copyWith(reminderTime: time));

  void setFrequency(StudyFrequency frequency) =>
      _save((p) => p.copyWith(frequency: frequency));

  void dismissFailure() {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(StudyPrefsState(prefs: current.prefs));
  }

  Future<bool> _allowed() async {
    try {
      return await ref.read(studyRemindersProvider).requestPermission();
    } on Object {
      return false;
    }
  }

  Future<void> _save(OnboardingPrefs Function(OnboardingPrefs) change) async {
    final current = state.value;
    if (current == null) return;
    final next = change(current.prefs);
    state = AsyncData(StudyPrefsState(prefs: next));
    try {
      await ref.read(profileRepositoryProvider).saveOnboardingPrefs(next);
    } on Object {
      if (ref.mounted) {
        state = AsyncData(
          StudyPrefsState(prefs: current.prefs, failure: saveFailed),
        );
      }
      return;
    }
    if (!ref.mounted) return;
    ref.invalidate(settingsPageProvider);
    await _remind(next);
  }

  /// Schedules the reminders of [prefs], or cancels them when off. A
  /// reminder that fails is reported; the choice stays saved.
  Future<void> _remind(OnboardingPrefs prefs) async {
    final reminders = ref.read(studyRemindersProvider);
    try {
      if ((prefs.studyReminders, prefs.frequency, prefs.reminderTime) case (
        true,
        final frequency?,
        final time?,
      )) {
        await reminders.schedule(ReminderPlan.of(frequency, time));
      } else {
        await reminders.cancel();
      }
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'classmeet',
          context: ErrorDescription('while scheduling the study reminders'),
        ),
      );
    }
  }
}

final studyPrefsProvider =
    AsyncNotifierProvider.autoDispose<StudyPrefsController, StudyPrefsState>(
      StudyPrefsController.new,
    );
