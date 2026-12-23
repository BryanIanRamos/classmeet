import 'package:classmeet/core/env.dart';
import 'package:classmeet/core/router/app_bottom_nav.dart';
import 'package:classmeet/core/router/not_found_screen.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/inputs/app_text_field.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:classmeet/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:classmeet/features/home/presentation/screens/home_dashboard_screen.dart';
import 'package:classmeet/features/onboarding/presentation/screens/academic_profile_screen.dart';
import 'package:classmeet/features/onboarding/presentation/screens/privacy_consent_screen.dart';
import 'package:classmeet/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:classmeet/features/onboarding/presentation/screens/study_routine_screen.dart';
import 'package:classmeet/features/onboarding/presentation/screens/welcome_screen.dart';
import 'package:classmeet/features/play/presentation/screens/play_hub_screen.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:classmeet/features/study/presentation/screens/study_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'router_test_helpers.dart';

void main() {
  testWidgets('every app path opens a screen, without redirects', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    for (final path in allPaths) {
      await goTo(tester, container, path);
      expect(tester.takeException(), isNull, reason: path);
      expect(find.byType(NotFoundScreen), findsNothing, reason: path);
      if (handOverPaths.contains(path)) continue;
      expect(currentLocation(container), path, reason: path);
    }
  });

  testWidgets('route parameters reach the screen', (tester) async {
    final container = await pumpApp(tester);
    await goTo(tester, container, Routes.reader('week-2', tab: 'visual'));
    final reader = tester.widget<ReaderScreen>(find.byType(ReaderScreen));
    expect(reader.materialId, 'week-2');
    expect(reader.tab, 'visual');

    await goTo(tester, container, Routes.studyClasses);
    expect(tester.widget<StudyScreen>(find.byType(StudyScreen)).tab, 'classes');
  });

  testWidgets('an unknown path shows the styled not-found screen', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    await goTo(tester, container, '/nowhere');
    expect(find.byType(NotFoundScreen), findsOneWidget);
    expect(find.text(NotFoundScreen.title), findsOneWidget);

    await tester.tap(find.text('Go home'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeDashboardScreen), findsOneWidget);
  });

  testWidgets('tab roots show the shell bar, detail flows cover it', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    for (final tab in [
      Routes.home,
      Routes.study,
      Routes.play,
      Routes.friends,
    ]) {
      await goTo(tester, container, tab);
      expect(find.byType(AppBottomNav), findsOneWidget, reason: tab);
    }
    for (final detail in [
      Routes.notifications,
      Routes.course('ite13'),
      Routes.quizSetup('q1'),
      Routes.profile,
    ]) {
      await goTo(tester, container, detail);
      expect(find.byType(AppBottomNav), findsNothing, reason: detail);
    }
    // The Create screen (121) covers the shell but draws its own bar.
    await goTo(tester, container, Routes.create);
    expect(find.byType(AppBottomNav), findsOneWidget);
    // Its wallet and drafts load without a loader: let the fakes answer.
    await tester.pump(const Duration(milliseconds: Env.fakeLatencyMs));
  });

  testWidgets('a nested detail keeps its tab root underneath', (tester) async {
    final container = await pumpApp(tester);
    await goTo(tester, container, Routes.notifications);
    expect(routerOf(container).canPop(), isTrue);

    routerOf(container).pop();
    await tester.pumpAndSettle();
    expect(find.byType(HomeDashboardScreen), findsOneWidget);
  });

  testWidgets('the shell bar switches tabs', (tester) async {
    final container = await pumpApp(tester);
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    expect(find.byType(PlayHubScreen), findsOneWidget);
    expect(currentLocation(container), Routes.play);
    // The hub's last section (Semester Rush invites) loads after the rest.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  });

  group('onboarding gate', () {
    testWidgets('a signed-out launch opens the splash', (tester) async {
      await pumpApp(tester, status: SessionStatus.signedOut);
      expect(find.byType(SplashScreen), findsOneWidget);
    });

    testWidgets('signed-out users are sent from a tab to the splash', (
      tester,
    ) async {
      final container = await pumpApp(tester, status: SessionStatus.signedOut);
      await goTo(tester, container, Routes.play);
      expect(find.byType(SplashScreen), findsOneWidget);
    });

    testWidgets('sign-up through the routine step lands on Home', (
      tester,
    ) async {
      final container = await pumpApp(tester, status: SessionStatus.signedOut);
      Future<void> tapLink(String label) async {
        await tester.ensureVisible(find.widgetWithText(AppButton, label).first);
        await tester.tap(find.widgetWithText(AppButton, label).first);
        await tester.pumpAndSettle();
      }

      await tapLink('Get started');
      expect(find.byType(WelcomeScreen), findsOneWidget);
      await tapLink('Get started');
      expect(find.byType(SignUpScreen), findsOneWidget);
      // The real sign-up form (D-19): username, email, password.
      const form = {
        'Username': 'ollie',
        'Email': 'ollie@example.com',
        'Password': 'secret123',
      };
      for (final MapEntry(key: field, value: text) in form.entries) {
        await tester.enterText(
          find.descendant(
            of: find.byWidgetPredicate(
              (w) => w is AppTextField && w.placeholder == field,
            ),
            matching: find.byType(EditableText),
          ),
          text,
        );
      }
      await tester.pump();
      await tapLink('Continue');
      expect(find.byType(AcademicProfileScreen), findsOneWidget);
      expect(container.read(sessionProvider), SessionStatus.onboarding);

      // Mid-onboarding, the tabs are still closed.
      await goTo(tester, container, Routes.home);
      expect(find.byType(AcademicProfileScreen), findsOneWidget);

      await goTo(tester, container, Routes.onboardingRoutine);
      expect(find.byType(StudyRoutineScreen), findsOneWidget);
      // The real step 99 needs a goal, frequency, reminder and language.
      for (final option in ['15 min', 'Weekdays', 'Morning', 'Taglish']) {
        await tester.ensureVisible(find.text(option));
        await tester.tap(find.text(option));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.widgetWithText(AppButton, 'Continue'));
      await tapLink('Continue');
      // The privacy consent (AP4) ends onboarding.
      expect(find.byType(PrivacyConsentScreen), findsOneWidget);
      expect(container.read(sessionProvider), SessionStatus.onboarding);
      for (final label in [
        PrivacyConsentScreen.termsLabel,
        PrivacyConsentScreen.dataLabel,
      ]) {
        await tester.tap(find.text(label));
        await tester.pump();
      }
      await tapLink(PrivacyConsentScreen.agreeLabel);
      expect(container.read(sessionProvider), SessionStatus.ready);
      expect(find.byType(HomeDashboardScreen), findsOneWidget);
    });
  });
}
