import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/feedback/coming_soon_screen.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_profile_repository.dart';
import 'package:classmeet/data/models/onboarding_prefs.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:classmeet/features/planner/presentation/widgets/plan_row.dart';
import 'package:classmeet/features/profile/presentation/screens/accessibility_settings_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/language_settings_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/notification_settings_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/privacy_settings_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';
import '../play/mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// Settings (PP4): eight rows whose subtitles follow the student's choices,
/// with placeholder pages behind the ones not designed yet.

final _back = find.bySemanticsLabel('Back');
final _retry = find.text('Try again');

/// The settings rows whose pages are built (GAP-74), and those pages.
const _built = {
  SettingsLink.language: LanguageSettingsScreen,
  SettingsLink.notifications: NotificationSettingsScreen,
  SettingsLink.accessibility: AccessibilitySettingsScreen,
  SettingsLink.privacy: PrivacySettingsScreen,
};

Finder _row(SettingsLink link) => find.widgetWithText(PlanRow, link.title);

/// Profile repository with the student's own [prefs], whose prefs fail
/// while [failing] is set.
class _Profiles extends FakeProfileRepository {
  _Profiles({this.prefs = const OnboardingPrefs(), this.failing = false})
    : super(FakeConfig.instant);

  final OnboardingPrefs prefs;
  bool failing;

  @override
  Future<OnboardingPrefs> fetchOnboardingPrefs() async {
    if (failing) throw const RepositoryException('stub failure');
    return prefs;
  }
}

Future<void> _open(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  List<Override> overrides = const [],
  String location = Routes.settings,
}) async {
  const size = Size(428, 926);
  useSize(tester, size);
  // A fresh scope each time: the navigator key is shared by every test.
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    config: config,
    location: location,
    overrides: overrides,
  );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Pumps [SettingsScreen] alone, so a layout check sees only this page.
Future<void> _pumpAlone(
  WidgetTester tester, {
  required Size size,
  required double textScale,
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        initialSessionStatusProvider.overrideWithValue(SessionStatus.ready),
      ],
      retry: (_, _) => null,
      child: MaterialApp(theme: AppTheme.light, home: const SettingsScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  group('SettingsScreen (PP4): rows', () {
    testWidgets('shows the eight rows with their lines', (tester) async {
      await _open(tester);

      expect(find.text(SettingsScreen.title), findsOneWidget);
      for (final link in SettingsLink.values) {
        await tester.ensureVisible(_row(link));
        expect(_row(link), findsOneWidget, reason: link.title);
      }
      expect(find.text(SettingsScreen.accountLine), findsOneWidget);
      expect(find.text('Explanations in English'), findsOneWidget);
      expect(find.text('Reminders off'), findsOneWidget);
      expect(find.text('120 MB used · Wi-Fi only'), findsOneWidget);
      expect(find.text(SettingsScreen.accessibilityLine), findsOneWidget);
      expect(find.text(SettingsScreen.privacyLine), findsOneWidget);
      expect(find.text(SettingsScreen.helpLine), findsOneWidget);
      expect(find.text('Signed in as student@example.com'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets("the student's language and reminders show", (tester) async {
      await _open(
        tester,
        overrides: [
          profileRepositoryProvider.overrideWithValue(
            _Profiles(
              prefs: const OnboardingPrefs(
                language: LearningLanguage.taglish,
                reminderTime: ReminderTime.evening,
                studyReminders: true,
              ),
            ),
          ),
        ],
      );
      expect(find.text('Explanations in Taglish'), findsOneWidget);
      expect(find.text('Reminders at 7 PM'), findsOneWidget);
    });

    test('the lines read well', () {
      String reminders(ReminderTime time) => SettingsScreen.remindersLineOf(
        OnboardingPrefs(reminderTime: time, studyReminders: true),
      );
      expect(reminders(ReminderTime.morning), 'Reminders at 8 AM');
      expect(reminders(ReminderTime.afternoon), 'Reminders at 1 PM');
      expect(
        SettingsScreen.remindersLineOf(
          const OnboardingPrefs(reminderTime: ReminderTime.evening),
        ),
        'Reminders off',
      );
      expect(
        SettingsScreen.storageLineOf(0, wifiOnly: false),
        '0 B used · Any network',
      );
      expect(SettingsLink.titleOf('privacy'), 'Privacy and data');
      expect(SettingsLink.titleOf('nope'), SettingsScreen.title);
    });
  });

  group('SettingsScreen (PP4): navigation', () {
    for (final link in SettingsLink.values.where(
      (l) => l.slug != null && !_built.containsKey(l),
    )) {
      testWidgets('${link.title} opens its placeholder (GAP-74)', (
        tester,
      ) async {
        await _open(tester);
        await _tap(tester, _row(link));
        expect(location(tester), Routes.settingsPage(link.slug!));
        expect(find.byType(ComingSoonScreen), findsOneWidget);
        expect(find.text(link.title), findsOneWidget);
      });
    }

    for (final MapEntry(key: link, value: page) in _built.entries) {
      testWidgets('${link.title} opens its page', (tester) async {
        await _open(tester);
        await _tap(tester, _row(link));
        expect(location(tester), Routes.settingsPage(link.slug!));
        expect(find.byType(page), findsOneWidget);
      });
    }

    testWidgets('Account opens Edit profile', (tester) async {
      await _open(tester);
      await _tap(tester, _row(SettingsLink.account));
      expect(location(tester), Routes.editProfile);
      expect(find.byType(EditProfileScreen), findsOneWidget);
    });

    testWidgets('Downloads and storage opens Downloads', (tester) async {
      await _open(tester);
      await _tap(tester, _row(SettingsLink.downloads));
      expect(location(tester), Routes.downloads);
    });

    testWidgets('Log out signs out and lands on the splash', (tester) async {
      await _open(tester);
      await _tap(tester, _row(SettingsLink.logOut));
      expect(location(tester), Routes.splash);
    });

    testWidgets('the back button pops', (tester) async {
      await _open(tester);
      await _tap(tester, _back);
      expect(location(tester), Routes.home);
    });

    testWidgets('a deep link goes back to Profile', (tester) async {
      await _open(tester);
      router(tester).go(Routes.settings);
      await tester.pumpAndSettle();
      await _tap(tester, _back);
      expect(location(tester), Routes.profile);
    });
  });

  group('SettingsScreen (PP4): failures', () {
    testWidgets('an error shows the error state with a retry', (tester) async {
      await _open(tester, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(_retry, findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Try again loads the rows once the repository recovers', (
      tester,
    ) async {
      final profiles = _Profiles(failing: true);
      await _open(
        tester,
        overrides: [profileRepositoryProvider.overrideWithValue(profiles)],
      );
      expect(find.byType(ErrorState), findsOneWidget);

      profiles.failing = false;
      await tester.tap(_retry);
      await tester.pumpAndSettle();

      expect(find.byType(ErrorState), findsNothing);
      expect(_row(SettingsLink.account), findsOneWidget);
    });
  });

  group('SettingsScreen (PP4): layout', () {
    for (final size in const [Size(360, 640), Size(428, 926)]) {
      for (final scale in const [1.0, 1.3]) {
        testWidgets(
          'no overflow at ${size.width}x${size.height}, text $scale',
          (tester) async {
            await _pumpAlone(tester, size: size, textScale: scale);
            expect(tester.takeException(), isNull);
            final last = _row(SettingsLink.logOut);
            await tester.ensureVisible(last);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(tester.getRect(last).bottom, lessThanOrEqualTo(size.height));
          },
        );
      }
    }
  });
}
