import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_profile_repository.dart';
import 'package:classmeet/data/models/onboarding_prefs.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/streak_run_controller.dart';
import 'package:classmeet/features/play/presentation/screens/streak_run_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/premium_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/profile_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/settings_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/wallet_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// The student who picked Taglish explanations and evening reminders, as
/// PP4 shows them.
class _TaglishProfiles extends FakeProfileRepository {
  _TaglishProfiles() : super(FakeConfig.instant);

  @override
  Future<OnboardingPrefs> fetchOnboardingPrefs() async => const OnboardingPrefs(
    schoolId: 'csu',
    language: LearningLanguage.taglish,
    reminderTime: ReminderTime.evening,
    studyReminders: true,
  );
}

/// The run on screen and its controller.
StreakRunController _run(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(StreakRunScreen)),
).read(streakRunControllerProvider(_quiz).notifier);

StreakRunState _state(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(StreakRunScreen)),
).read(streakRunControllerProvider(_quiz)).requireValue;

const _quiz = 'intro-computing';

/// Plays [answers] in order: true for the right answer, false for a wrong
/// one.
Future<void> _play(WidgetTester tester, List<bool> answers) async {
  for (final right in answers) {
    final q = _state(tester).question;
    _run(tester).answer(right ? q.correctIndex : (q.correctIndex == 0 ? 1 : 0));
    await _run(tester).next();
  }
  // Builds the page the run ends on, so its pictures load.
  await tester.pump();
}

/// Profile and play v2 (Phase 23): Profile (PP1), the wallet (PP2),
/// Premium (PP3), Settings (PP4) and Streak Run (PP6, PP7).
void main() {
  final overrides = [fakeConfigProvider.overrideWithValue(FakeConfig.instant)];

  testWidgets('PP1 profile', (tester) async {
    await renderScreen(
      tester,
      'bf-profile-play/PP1_profile',
      const ProfileScreen(),
      overrides: overrides,
    );
  });

  testWidgets('PP2 wallet', (tester) async {
    await renderScreen(
      tester,
      'bf-profile-play/PP2_wallet',
      const WalletScreen(),
      overrides: overrides,
    );
  });

  testWidgets('PP3 premium', (tester) async {
    await renderScreen(
      tester,
      'bf-profile-play/PP3_premium',
      const PremiumScreen(),
      overrides: overrides,
    );
  });

  testWidgets('PP4 settings', (tester) async {
    await renderScreen(
      tester,
      'bf-profile-play/PP4_settings',
      const SettingsScreen(),
      overrides: [
        ...overrides,
        profileRepositoryProvider.overrideWithValue(_TaglishProfiles()),
      ],
    );
  });

  final runOverrides = [
    ...overrides,
    streakRunClockProvider.overrideWithValue(false),
  ];

  testWidgets('PP6 streak run', (tester) async {
    await renderScreen(
      tester,
      'bf-profile-play/PP6_streak_run',
      const StreakRunScreen(quizId: _quiz),
      overrides: runOverrides,
      prepare: (tester) async {
        // Three right answers, then six seconds on the fourth question.
        await _play(tester, [true, true, true]);
        for (var i = 0; i < 6; i++) {
          _run(tester).tick();
        }
      },
    );
  });

  testWidgets('PP7 streak run results', (tester) async {
    await renderScreen(
      tester,
      'bf-profile-play/PP7_streak_run_results',
      const StreakRunScreen(quizId: _quiz),
      overrides: runOverrides,
      prepare: (tester) => _play(tester, [
        ...List.filled(5, true),
        false,
        ...List.filled(3, true),
        false,
        ...List.filled(2, true),
        false,
      ]),
    );
  });
}
