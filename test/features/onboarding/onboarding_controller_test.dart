import 'package:classmeet/core/clock.dart';
import 'package:classmeet/data/device/study_reminders.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/onboarding_prefs.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:classmeet/features/onboarding/application/onboarding_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 6, 9, 30);

Future<ProviderContainer> loaded({
  FakeConfig config = FakeConfig.instant,
  StudyReminders? reminders,
}) async {
  final container = ProviderContainer(
    overrides: [
      fakeConfigProvider.overrideWithValue(config),
      clockProvider.overrideWithValue(() => _now),
      initialSessionStatusProvider.overrideWithValue(SessionStatus.onboarding),
      if (reminders != null)
        studyRemindersProvider.overrideWithValue(reminders),
    ],
  );
  addTearDown(container.dispose);
  await container.read(onboardingControllerProvider.future);
  return container;
}

OnboardingPrefs prefsOf(ProviderContainer c) =>
    c.read(onboardingControllerProvider).requireValue;

OnboardingController controllerOf(ProviderContainer c) =>
    c.read(onboardingControllerProvider.notifier);

void main() {
  test('loads the saved prefs (the school from the profile)', () async {
    final c = await loaded();
    expect(prefsOf(c).schoolId, 'csu');
    expect(prefsOf(c).academicComplete, isFalse);
  });

  test('changing the school clears college and program', () async {
    final c = await loaded();
    controllerOf(c)
      ..selectCollege('csu-ccis')
      ..selectProgram('csu-bsit')
      ..selectYearLevel(YearLevel.second);
    expect(prefsOf(c).academicComplete, isTrue);

    controllerOf(c).selectSchool('fsuu');
    expect(prefsOf(c).schoolId, 'fsuu');
    expect(prefsOf(c).collegeId, isNull);
    expect(prefsOf(c).programId, isNull);
    expect(prefsOf(c).yearLevel, YearLevel.second, reason: 'kept');
  });

  test('changing the college clears the program only', () async {
    final c = await loaded();
    controllerOf(c)
      ..selectCollege('csu-ccis')
      ..selectProgram('csu-bsit')
      ..selectCollege('csu-coe');
    expect(prefsOf(c).collegeId, 'csu-coe');
    expect(prefsOf(c).programId, isNull);
    expect(prefsOf(c).schoolId, 'csu');
  });

  test('subjectsProvider serves the six 97 chips', () async {
    final c = await loaded();
    final subjects = await c.read(subjectsProvider('csu-bsit').future);
    expect(subjects.map((s) => s.name), contains('Computer Programming'));
    expect(subjects, hasLength(6));
  });

  test('subjects toggle on and off', () async {
    final c = await loaded();
    controllerOf(c)
      ..toggleSubject('a')
      ..toggleSubject('b')
      ..toggleSubject('a');
    expect(prefsOf(c).subjectIds, {'b'});
  });

  test('study methods stop at three (98)', () async {
    final c = await loaded();
    final controller = controllerOf(c);
    for (final method in StudyMethod.values) {
      controller.toggleStudyMethod(method);
    }
    expect(prefsOf(c).studyMethods, hasLength(OnboardingPrefs.maxStudyMethods));
    controller.toggleStudyMethod(prefsOf(c).studyMethods.first);
    expect(prefsOf(c).studyMethods, hasLength(2));
  });

  test('finish saves the answers and the consent, then marks the session '
      'ready', () async {
    final c = await loaded();
    expect(prefsOf(c).consentedAt, isNull);
    controllerOf(c)
      ..selectCollege('csu-ccis')
      ..selectLanguage(LearningLanguage.taglish);
    await controllerOf(c).finish(studyReminders: true);

    expect(c.read(sessionProvider), SessionStatus.ready);
    final saved = await c
        .read(profileRepositoryProvider)
        .fetchOnboardingPrefs();
    expect(saved.collegeId, 'csu-ccis');
    expect(saved.language, LearningLanguage.taglish);
    expect(saved.consentedAt, _now);
    expect(saved.studyReminders, isTrue);
    expect(prefsOf(c).consentedAt, _now);
  });

  group('finish and the study reminders (10.6)', () {
    test('schedules the routine once notifications are allowed', () async {
      final reminders = SilentStudyReminders();
      final c = await loaded(reminders: reminders);
      controllerOf(c)
        ..selectFrequency(StudyFrequency.fewDaysAWeek)
        ..selectReminderTime(ReminderTime.evening);
      await controllerOf(c).finish(studyReminders: true);

      final plan = reminders.scheduled!;
      expect((plan.hour, plan.minute), (19, 0));
      expect(plan.weekdays, {
        DateTime.monday,
        DateTime.wednesday,
        DateTime.friday,
      });
      expect(c.read(sessionProvider), SessionStatus.ready);
    });

    test(
      'without study reminders nothing is asked or scheduled (INC-45)',
      () async {
        final reminders = _CountingReminders();
        final c = await loaded(reminders: reminders);
        controllerOf(c)
          ..selectFrequency(StudyFrequency.everyDay)
          ..selectReminderTime(ReminderTime.morning);
        await controllerOf(c).finish(studyReminders: false);

        expect(reminders.asked, 0);
        expect(reminders.scheduled, isNull);
        expect(prefsOf(c).studyReminders, isFalse);
        expect(c.read(sessionProvider), SessionStatus.ready);
      },
    );

    test('refused notifications schedule nothing', () async {
      final reminders = SilentStudyReminders(allowed: false);
      final c = await loaded(reminders: reminders);
      controllerOf(c)
        ..selectFrequency(StudyFrequency.everyDay)
        ..selectReminderTime(ReminderTime.morning);
      await controllerOf(c).finish(studyReminders: true);

      expect(reminders.scheduled, isNull);
      expect(c.read(sessionProvider), SessionStatus.ready);
    });

    test('without a routine there is nothing to schedule', () async {
      final reminders = SilentStudyReminders();
      final c = await loaded(reminders: reminders);
      expect(prefsOf(c).frequency, isNull);
      await controllerOf(c).finish(studyReminders: true);

      expect(reminders.scheduled, isNull);
      expect(c.read(sessionProvider), SessionStatus.ready);
    });

    test('a failing reminder is reported and onboarding finishes', () async {
      final reported = <FlutterErrorDetails>[];
      final previous = FlutterError.onError;
      FlutterError.onError = reported.add;
      addTearDown(() => FlutterError.onError = previous);

      final c = await loaded(reminders: _BrokenReminders());
      controllerOf(c)
        ..selectFrequency(StudyFrequency.weekdays)
        ..selectReminderTime(ReminderTime.afternoon);
      await controllerOf(c).finish(studyReminders: true);

      expect(reported, hasLength(1));
      expect(reported.single.exception, isA<StateError>());
      expect(c.read(sessionProvider), SessionStatus.ready);
    });
  });

  test('a failed load ignores edits and reports the error', () async {
    final c = ProviderContainer(
      overrides: [
        fakeConfigProvider.overrideWithValue(
          const FakeConfig(
            scenario: FakeScenario.error,
            latency: Duration.zero,
          ),
        ),
      ],
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    await expectLater(
      c.read(onboardingControllerProvider.future),
      throwsA(anything),
    );
    controllerOf(c).selectYearLevel(YearLevel.first);
    expect(c.read(onboardingControllerProvider).hasError, isTrue);
  });
}

/// Allows notifications, then fails to schedule them.
final class _BrokenReminders implements StudyReminders {
  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> schedule(ReminderPlan plan) =>
      Future.error(StateError('no notification channel'));

  @override
  Future<void> cancel() async {}
}

/// Counts the permission requests.
final class _CountingReminders implements StudyReminders {
  int asked = 0;
  ReminderPlan? scheduled;

  @override
  Future<bool> requestPermission() async {
    asked++;
    return true;
  }

  @override
  Future<void> schedule(ReminderPlan plan) async => scheduled = plan;

  @override
  Future<void> cancel() async => scheduled = null;
}
