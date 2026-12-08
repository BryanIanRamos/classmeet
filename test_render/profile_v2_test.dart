import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_profile_repository.dart';
import 'package:classmeet/data/models/onboarding_prefs.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/profile/presentation/screens/premium_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/profile_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/settings_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/wallet_screen.dart';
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
  );
}

/// Profile and play v2 (Phase 23): Profile (PP1), the wallet (PP2),
/// Premium (PP3) and Settings (PP4).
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
}
