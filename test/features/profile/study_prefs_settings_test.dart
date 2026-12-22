import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/core/widgets/selection/app_toggle.dart';
import 'package:classmeet/core/widgets/selection/app_toggle_row.dart';
import 'package:classmeet/core/widgets/selection/selectable_card.dart';
import 'package:classmeet/data/device/study_reminders.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_profile_repository.dart';
import 'package:classmeet/data/models/onboarding_prefs.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/profile/application/study_prefs_controller.dart';
import 'package:classmeet/features/profile/presentation/screens/language_settings_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/notification_settings_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import '../play/mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// Settings → Language and Notifications (GAP-74).

/// Profile repository holding [prefs]; saves fail while [failing] is set.
class _Profiles extends FakeProfileRepository {
  _Profiles([this.prefs = const OnboardingPrefs()]) : super(FakeConfig.instant);

  OnboardingPrefs prefs;
  bool failing = false;

  @override
  Future<OnboardingPrefs> fetchOnboardingPrefs() async => prefs;

  @override
  Future<void> saveOnboardingPrefs(OnboardingPrefs prefs) async {
    if (failing) throw const RepositoryException('stub failure');
    this.prefs = prefs;
  }
}

Future<void> _open(
  WidgetTester tester,
  String location, {
  required _Profiles profiles,
  StudyReminders? reminders,
  Size size = const Size(428, 926),
  FakeConfig config = FakeConfig.instant,
}) async {
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    config: config,
    size: size,
    location: location,
    overrides: <Override>[
      profileRepositoryProvider.overrideWithValue(profiles),
      studyRemindersProvider.overrideWithValue(
        reminders ?? SilentStudyReminders(),
      ),
    ],
  );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

bool _selected(WidgetTester tester, Key key) {
  final w = tester.widget(find.byKey(key));
  return w is SelectableCard ? w.selected : (w as AppChip).selected;
}

final _language = Routes.settingsPage('language');
final _toggle = find.descendant(
  of: find.byKey(NotificationSettingsScreen.toggleKey),
  matching: find.byType(AppToggle),
);
final _notifications = Routes.settingsPage('notifications');

void main() {
  group('Language', () {
    testWidgets('shows the choice and saves a new one', (tester) async {
      final profiles = _Profiles(
        const OnboardingPrefs(language: LearningLanguage.taglish),
      );
      await _open(tester, _language, profiles: profiles);
      expect(find.text(LanguageSettingsScreen.title), findsOneWidget);
      final taglish = LanguageSettingsScreen.optionKeyOf(
        LearningLanguage.taglish,
      );
      expect(_selected(tester, taglish), isTrue);

      final tagalog = LanguageSettingsScreen.optionKeyOf(
        LearningLanguage.tagalog,
      );
      await _tap(tester, find.byKey(tagalog));
      expect(_selected(tester, tagalog), isTrue);
      expect(profiles.prefs.language, LearningLanguage.tagalog);
    });

    testWidgets('a failed save puts the old choice back', (tester) async {
      final profiles = _Profiles()..failing = true;
      await _open(tester, _language, profiles: profiles);
      final english = LanguageSettingsScreen.optionKeyOf(
        LearningLanguage.english,
      );
      expect(_selected(tester, english), isTrue);
      await _tap(
        tester,
        find.byKey(
          LanguageSettingsScreen.optionKeyOf(LearningLanguage.taglish),
        ),
      );
      expect(_selected(tester, english), isTrue);
      expect(find.text(StudyPrefsController.saveFailed), findsOneWidget);
    });

    testWidgets('Settings shows the new language when back', (tester) async {
      final profiles = _Profiles();
      await _open(tester, Routes.settings, profiles: profiles);
      await _tap(tester, find.text(SettingsLink.language.title));
      await _tap(
        tester,
        find.byKey(
          LanguageSettingsScreen.optionKeyOf(LearningLanguage.taglish),
        ),
      );
      await _tap(tester, find.bySemanticsLabel('Back'));
      expect(find.text('Explanations in Taglish'), findsOneWidget);
    });
  });

  group('Notifications', () {
    testWidgets('turning reminders on schedules them; off cancels', (
      tester,
    ) async {
      final profiles = _Profiles();
      final reminders = SilentStudyReminders();
      await _open(
        tester,
        _notifications,
        profiles: profiles,
        reminders: reminders,
      );
      expect(
        tester
            .widget<AppToggleRow>(
              find.byKey(NotificationSettingsScreen.toggleKey),
            )
            .value,
        isFalse,
      );
      expect(find.text(NotificationSettingsScreen.timeTitle), findsNothing);

      await _tap(tester, _toggle);
      expect(profiles.prefs.studyReminders, isTrue);
      expect(profiles.prefs.reminderTime, ReminderTime.evening);
      expect(reminders.scheduled?.hour, 19);
      expect(reminders.scheduled?.weekdays.length, 7);

      await _tap(
        tester,
        find.byKey(NotificationSettingsScreen.timeKeyOf(ReminderTime.morning)),
      );
      expect(reminders.scheduled?.hour, 8);
      await _tap(
        tester,
        find.byKey(
          NotificationSettingsScreen.frequencyKeyOf(StudyFrequency.weekdays),
        ),
      );
      expect(reminders.scheduled?.weekdays.length, 5);
      expect(
        _selected(
          tester,
          NotificationSettingsScreen.frequencyKeyOf(StudyFrequency.weekdays),
        ),
        isTrue,
      );

      await _tap(tester, _toggle);
      expect(profiles.prefs.studyReminders, isFalse);
      expect(reminders.scheduled, isNull);
      expect(find.text(NotificationSettingsScreen.timeTitle), findsNothing);
    });

    testWidgets('notifications not allowed: stays off and says so', (
      tester,
    ) async {
      final profiles = _Profiles();
      await _open(
        tester,
        _notifications,
        profiles: profiles,
        reminders: SilentStudyReminders(allowed: false),
      );
      await _tap(tester, _toggle);
      expect(profiles.prefs.studyReminders, isFalse);
      expect(find.text(StudyPrefsController.notAllowed), findsOneWidget);
    });

    testWidgets('fits 360 with text ×1.3', (tester) async {
      setTextScale(tester, 1.3);
      await _open(
        tester,
        _notifications,
        size: const Size(360, 640),
        profiles: _Profiles(
          const OnboardingPrefs(
            studyReminders: true,
            reminderTime: ReminderTime.evening,
            frequency: StudyFrequency.everyDay,
          ),
        ),
      );
      expect(
        find.text(NotificationSettingsScreen.frequencyTitle),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  test('time labels read well', () {
    expect(
      NotificationSettingsScreen.timeLabelOf(ReminderTime.evening),
      'Evening · 7 PM',
    );
  });

  testWidgets('a failed load retries', (tester) async {
    await _openFailing(tester);
    expect(find.byType(ErrorState), findsOneWidget);
  });
}

Future<void> _openFailing(WidgetTester tester) async {
  useSize(tester, const Size(428, 926));
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    location: Routes.settingsPage('language'),
    overrides: [
      profileRepositoryProvider.overrideWithValue(
        FakeProfileRepository(
          const FakeConfig(
            scenario: FakeScenario.error,
            latency: Duration.zero,
          ),
        ),
      ),
    ],
  );
}
