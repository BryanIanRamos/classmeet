import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/inputs/app_text_field.dart';
import 'package:classmeet/data/fakes/fake_auth_repository.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/auth_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/auth/presentation/screens/login_screen.dart';
import 'package:classmeet/features/auth/presentation/screens/new_password_screen.dart';
import 'package:classmeet/features/auth/presentation/screens/reset_code_screen.dart';
import 'package:classmeet/features/auth/presentation/widgets/reset_code_field.dart';
import 'package:classmeet/features/onboarding/presentation/screens/welcome_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'auth_test_helpers.dart';

const _email = 'bryanramos@gmail.com';

/// Password recovery only: every code is wrong, and a resend fails while
/// [failResend].
class _WrongCodes implements AuthRepository {
  int resends = 0;
  bool failResend = false;

  @override
  Future<String?> verifyResetCode({
    required String email,
    required String code,
  }) async => null;

  @override
  Future<void> requestPasswordReset(String email) async {
    resends++;
    if (failResend) throw const RepositoryException('resend failed');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _typeCode(WidgetTester tester, String code) async {
  await tester.enterText(
    find.descendant(
      of: find.byType(ResetCodeField),
      matching: find.byType(EditableText),
    ),
    code,
  );
  await tester.pump();
}

void main() {
  test('the email is masked as AP2 shows it', () {
    expect(ResetCodeScreen.maskEmail(_email), 'bryan***@gmail.com');
    expect(
      ResetCodeScreen.maskEmail('ollie@example.com'),
      'oll***@example.com',
    );
    expect(ResetCodeScreen.maskEmail('ab@x.io'), 'a***@x.io');
    expect(ResetCodeScreen.maskEmail('a@x.io'), 'a***@x.io');
    expect(ResetCodeScreen.maskEmail('nobody'), 'nobody');
    expect(
      ResetCodeScreen.captionOf(_email),
      'Check your email at bryan***@gmail.com and enter the 5-digit code to '
      'reset your password.',
    );
  });

  test('the recovery paths', () {
    expect(Routes.forgotPasswordFor(''), '/forgot-password');
    expect(
      Uri.parse(Routes.forgotPasswordFor('a+b@x.io')).queryParameters['email'],
      'a+b@x.io',
    );
    expect(
      Uri.parse(Routes.resetCode(_email)).queryParameters['email'],
      _email,
    );
    expect(Routes.newPassword('reset-12345'), contains('token=reset-12345'));
  });

  group('AP2 reset code', () {
    testWidgets('a right code opens AP3 in its place', (tester) async {
      final container = await pumpAuth(tester, Routes.resetCode(_email));
      expect(find.text(ResetCodeScreen.title), findsOneWidget);
      expect(find.text(ResetCodeScreen.captionOf(_email)), findsOneWidget);
      expect(button(tester, ResetCodeScreen.verifyLabel).onPressed, isNull);

      // Only digits, at most five.
      await _typeCode(tester, '1a2b3c4d5e6');
      expect(find.text('1'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('6'), findsNothing);
      expect(button(tester, ResetCodeScreen.verifyLabel).onPressed, isNotNull);

      await tester.tap(
        find.widgetWithText(AppButton, ResetCodeScreen.verifyLabel),
      );
      await tester.pumpAndSettle();
      expect(location(container), '/forgot-password/new');
      expect(find.byType(NewPasswordScreen), findsOneWidget);
      expect(find.byType(ResetCodeScreen), findsNothing);
    });

    testWidgets('a wrong code says so until it changes', (tester) async {
      await pumpAuth(
        tester,
        Routes.resetCode(_email),
        overrides: [authRepositoryProvider.overrideWithValue(_WrongCodes())],
      );
      await _typeCode(tester, '00000');
      await tester.tap(
        find.widgetWithText(AppButton, ResetCodeScreen.verifyLabel),
      );
      await tester.pumpAndSettle();
      expect(find.text(ResetCodeScreen.wrongCode), findsOneWidget);
      expect(find.byType(ResetCodeScreen), findsOneWidget);
      await _typeCode(tester, '0000');
      expect(find.text(ResetCodeScreen.wrongCode), findsNothing);
    });

    testWidgets('Resend email sends again and says so', (tester) async {
      final auth = _WrongCodes();
      await pumpAuth(
        tester,
        Routes.resetCode(_email),
        overrides: [authRepositoryProvider.overrideWithValue(auth)],
      );
      await tapSpan(tester, ResetCodeScreen.resendLabel);
      expect(auth.resends, 1);
      expect(find.text(ResetCodeScreen.resentTitle), findsOneWidget);
      expect(
        find.text('A new code is on its way to bryan***@gmail.com.'),
        findsOneWidget,
      );

      auth.failResend = true;
      await tapSpan(tester, ResetCodeScreen.resendLabel);
      expect(auth.resends, 2);
      expect(find.text(ResetCodeScreen.resentTitle), findsNothing);
      expect(find.text(ResetCodeScreen.resendFailure), findsOneWidget);
    });

    testWidgets('error scenario: the check fails with a notice', (
      tester,
    ) async {
      await pumpAuth(tester, Routes.resetCode(_email), config: authErrorConfig);
      await _typeCode(tester, '12345');
      await tester.tap(
        find.widgetWithText(AppButton, ResetCodeScreen.verifyLabel),
      );
      await tester.pumpAndSettle();
      expect(find.text(ResetCodeScreen.verifyFailure), findsOneWidget);
      expect(find.byType(ResetCodeScreen), findsOneWidget);
    });
  });

  group('AP3 new password', () {
    final path = Routes.newPassword('${FakeAuthRepository.tokenPrefix}12345');

    testWidgets('checks the rule and the match', (tester) async {
      await pumpAuth(tester, path);
      expect(find.text(NewPasswordScreen.title), findsOneWidget);
      expect(find.text(NewPasswordScreen.caption), findsOneWidget);
      expect(button(tester, NewPasswordScreen.submitLabel).onPressed, isNull);
      await type(tester, NewPasswordScreen.newLabel, 'short');
      await type(tester, NewPasswordScreen.confirmLabel, 'shorter');
      await tester.tap(
        find.widgetWithText(AppButton, NewPasswordScreen.submitLabel),
      );
      await tester.pumpAndSettle();
      expect(find.text('Password needs at least 8 characters'), findsOneWidget);
      expect(find.text(NewPasswordScreen.mismatch), findsOneWidget);
      expect(find.byType(NewPasswordScreen), findsOneWidget);
    });

    testWidgets('Confirm opens Log in, which says it changed', (tester) async {
      final container = await pumpAuth(tester, path);
      for (final field in [
        NewPasswordScreen.newLabel,
        NewPasswordScreen.confirmLabel,
      ]) {
        final widget = tester.widget<AppTextField>(
          find.byWidgetPredicate(
            (w) => w is AppTextField && w.placeholder == field,
          ),
        );
        expect(widget.obscureText, isTrue, reason: field);
        await type(tester, field, 'new-secret');
      }
      await tester.tap(
        find.widgetWithText(AppButton, NewPasswordScreen.submitLabel),
      );
      await tester.pumpAndSettle();
      expect(location(container), Routes.login);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text(LoginScreen.changedTitle), findsOneWidget);

      // Nothing to go back to: Back opens the welcome screen.
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeScreen), findsOneWidget);
    });

    testWidgets('error scenario shows the alert', (tester) async {
      await pumpAuth(tester, path, config: authErrorConfig);
      await type(tester, NewPasswordScreen.newLabel, 'new-secret');
      await type(tester, NewPasswordScreen.confirmLabel, 'new-secret');
      await tester.tap(
        find.widgetWithText(AppButton, NewPasswordScreen.submitLabel),
      );
      await tester.pumpAndSettle();
      expect(find.text(NewPasswordScreen.failureTitle), findsOneWidget);
      expect(find.byType(NewPasswordScreen), findsOneWidget);
    });
  });

  for (final route in [Routes.resetCode(_email), Routes.newPassword('t')]) {
    testWidgets('$route fits 360 wide with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpAuth(tester, route, size: const Size(360, 800));
      expect(tester.takeException(), isNull);
    });
  }
}
