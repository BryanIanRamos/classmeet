import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/onboarding/presentation/screens/privacy_consent_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

void main() {
  testWidgets('AP4 privacy consent', (tester) async {
    await renderScreen(
      tester,
      'bf-account-planning/AP4_privacy_consent',
      const PrivacyConsentScreen(),
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
    );
  });
}
