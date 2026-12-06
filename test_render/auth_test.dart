import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:classmeet/features/auth/presentation/screens/login_screen.dart';
import 'package:classmeet/features/auth/presentation/screens/new_password_screen.dart';
import 'package:classmeet/features/auth/presentation/screens/reset_code_screen.dart';
import 'package:classmeet/features/auth/presentation/screens/school_sign_in_screen.dart';
import 'package:classmeet/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

void main() {
  final overrides = [fakeConfigProvider.overrideWithValue(FakeConfig.instant)];

  testWidgets('3.1 sign up', (tester) async {
    await renderScreen(
      tester,
      'onboarding/3.1_sign_up',
      const SignUpScreen(),
      overrides: overrides,
    );
  });

  testWidgets('AP1 log in', (tester) async {
    await renderScreen(
      tester,
      'bf-account-planning/AP1_log_in',
      const LoginScreen(),
      overrides: overrides,
    );
  });

  testWidgets('GAP-02 forgot password', (tester) async {
    await renderScreen(
      tester,
      'onboarding/GAP-02_forgot_password',
      const ForgotPasswordScreen(),
      overrides: overrides,
    );
  });

  testWidgets('AP2 password recovery, the code', (tester) async {
    await renderScreen(
      tester,
      'bf-account-planning/AP2_password_recovery_email',
      const ResetCodeScreen(email: 'bryanramos@gmail.com'),
      overrides: overrides,
    );
  });

  testWidgets('AP3 password recovery, the new password', (tester) async {
    await renderScreen(
      tester,
      'bf-account-planning/AP3_password_recovery_new_password',
      const NewPasswordScreen(token: 'reset-12345'),
      overrides: overrides,
    );
  });

  for (final (name, phase) in [
    ('AH1_school_sign_in_continue_with_carsu', SchoolSignInPhase.intro),
    ('AH2_school_sign_in_welcome_back', SchoolSignInPhase.connected),
    (
      'AH3_school_sign_in_connection_interrupted',
      SchoolSignInPhase.interrupted,
    ),
  ]) {
    testWidgets(name, (tester) async {
      await renderScreen(
        tester,
        'account-home/$name',
        SchoolSignInScreen(initialPhase: phase),
        overrides: overrides,
      );
    });
  }
}
