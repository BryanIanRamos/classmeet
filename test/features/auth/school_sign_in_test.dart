import 'dart:async';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/profile.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/auth_repository.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:classmeet/features/auth/presentation/screens/login_screen.dart';
import 'package:classmeet/features/auth/presentation/screens/school_sign_in_screen.dart';
import 'package:classmeet/features/onboarding/presentation/screens/academic_profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'auth_test_helpers.dart';

/// A school sign-in held until [gate] completes.
class _HeldSchool implements AuthRepository {
  final gate = Completer<UserProfile>();

  @override
  Future<UserProfile> signInWithSchool() => gate.future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AppStatusCard _card(WidgetTester tester) =>
    tester.widget<AppStatusCard>(find.byType(AppStatusCard));

Future<void> _tapButton(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(AppButton, label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('AH1, Continue to Carsu: AH2, then onboarding (96)', (
    tester,
  ) async {
    final container = await pumpAuth(tester, Routes.carsuSignIn);
    expect(find.text(SchoolSignInScreen.title), findsOneWidget);
    expect(_card(tester).title, SchoolSignInScreen.introTitle);
    expect(_card(tester).tone, AppStatusTone.sage);
    expect(find.text(SchoolSignInScreen.accountCaption), findsOneWidget);

    await _tapButton(tester, SchoolSignInScreen.continueLabel);
    expect(_card(tester).title, SchoolSignInScreen.connectedTitle);
    expect(_card(tester).tone, AppStatusTone.sprout);
    expect(find.text(SchoolSignInScreen.schoolName), findsOneWidget);
    expect(find.text(SchoolSignInScreen.emailLabel), findsNothing);
    expect(container.read(sessionProvider), SessionStatus.signedOut);

    await _tapButton(tester, SchoolSignInScreen.setUpLabel);
    expect(container.read(sessionProvider), SessionStatus.onboarding);
    expect(location(container), Routes.onboardingAcademic);
    expect(find.byType(AcademicProfileScreen), findsOneWidget);
  });

  testWidgets('no confirmation: AH3, Try again returns to AH1', (tester) async {
    await pumpAuth(tester, Routes.carsuSignIn, config: authErrorConfig);
    await _tapButton(tester, SchoolSignInScreen.continueLabel);
    expect(_card(tester).title, SchoolSignInScreen.interruptedTitle);
    expect(_card(tester).tone, AppStatusTone.talon);
    expect(find.text(SchoolSignInScreen.tryCaption), findsOneWidget);

    await _tapButton(tester, SchoolSignInScreen.tryAgainLabel);
    expect(_card(tester).title, SchoolSignInScreen.introTitle);
  });

  for (final config in [null, authErrorConfig]) {
    final name = config == null ? 'AH2' : 'AH3';
    testWidgets('Back on $name returns to AH1, then leaves', (tester) async {
      final container = await pumpAuth(
        tester,
        Routes.carsuSignIn,
        config: config ?? FakeConfig.instant,
      );
      await _tapButton(tester, SchoolSignInScreen.continueLabel);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(_card(tester).title, SchoolSignInScreen.introTitle);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      // The page below (the splash, where the test app starts).
      expect(find.byType(SchoolSignInScreen), findsNothing);
      expect(location(container), isNot(Routes.carsuSignIn));
    });
  }

  for (final fromInterrupted in [false, true]) {
    testWidgets(
      'Use email instead opens Log in${fromInterrupted ? ' (AH3)' : ''}',
      (tester) async {
        await pumpAuth(
          tester,
          Routes.carsuSignIn,
          config: fromInterrupted ? authErrorConfig : FakeConfig.instant,
        );
        if (fromInterrupted) {
          await _tapButton(tester, SchoolSignInScreen.continueLabel);
        }
        await _tapButton(tester, SchoolSignInScreen.emailLabel);
        expect(find.byType(LoginScreen), findsOneWidget);
      },
    );
  }

  testWidgets('both buttons wait while the school answers', (tester) async {
    final school = _HeldSchool();
    await pumpAuth(
      tester,
      Routes.carsuSignIn,
      overrides: [authRepositoryProvider.overrideWithValue(school)],
    );
    await tester.tap(
      find.widgetWithText(AppButton, SchoolSignInScreen.continueLabel),
    );
    await tester.pump();
    for (final label in [
      SchoolSignInScreen.continueLabel,
      SchoolSignInScreen.emailLabel,
    ]) {
      expect(button(tester, label).onPressed, isNull, reason: label);
    }
    school.gate.completeError(Exception('no answer'));
    await tester.pumpAndSettle();
    expect(_card(tester).title, SchoolSignInScreen.interruptedTitle);
  });

  for (final config in [null, authErrorConfig]) {
    final name = config == null ? 'AH1, AH2' : 'AH3';
    testWidgets('$name fit 360 wide with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpAuth(
        tester,
        Routes.carsuSignIn,
        config: config ?? FakeConfig.instant,
        size: const Size(360, 640),
      );
      expect(tester.takeException(), isNull);
      await _tapButton(tester, SchoolSignInScreen.continueLabel);
      expect(tester.takeException(), isNull);
    });
  }
}
