import 'dart:async';

import 'package:classmeet/app.dart';
import 'package:classmeet/core/router/app_router.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/selection/app_checkbox.dart';
import 'package:classmeet/data/device/study_reminders.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/onboarding_prefs.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:classmeet/features/auth/presentation/screens/legal_screen.dart';
import 'package:classmeet/features/home/presentation/screens/home_dashboard_screen.dart';
import 'package:classmeet/features/onboarding/application/onboarding_controller.dart';
import 'package:classmeet/features/onboarding/presentation/screens/privacy_consent_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Mid-onboarding with an evening routine, AP4 pushed over step 99.
Future<ProviderContainer> _pumpConsent(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  StudyReminders? reminders,
  Size size = const Size(428, 926),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final container = ProviderContainer(
    overrides: [
      fakeConfigProvider.overrideWithValue(config),
      initialSessionStatusProvider.overrideWithValue(SessionStatus.onboarding),
      if (reminders != null)
        studyRemindersProvider.overrideWithValue(reminders),
    ],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const ClassMeetApp(),
    ),
  );
  await tester.pumpAndSettle();
  container.read(routerProvider).go(Routes.onboardingRoutine);
  await tester.pumpAndSettle();
  if (container.read(onboardingControllerProvider).hasValue) {
    container.read(onboardingControllerProvider.notifier)
      ..selectFrequency(StudyFrequency.everyDay)
      ..selectReminderTime(ReminderTime.evening);
  }
  unawaited(container.read(routerProvider).push(Routes.onboardingConsent));
  await tester.pumpAndSettle();
  return container;
}

AppButton _agree(WidgetTester tester) => tester.widget<AppButton>(
  find.widgetWithText(AppButton, PrivacyConsentScreen.agreeLabel),
);

Future<void> _tick(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pump();
}

Future<void> _agreeAndContinue(WidgetTester tester) async {
  await tester.tap(
    find.widgetWithText(AppButton, PrivacyConsentScreen.agreeLabel),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows AP4 with nothing ticked', (tester) async {
    await _pumpConsent(tester);
    expect(find.text(PrivacyConsentScreen.title), findsOneWidget);
    expect(find.text(PrivacyConsentScreen.body), findsOneWidget);
    final boxes = tester.widgetList<AppCheckbox>(find.byType(AppCheckbox));
    expect(boxes.map((b) => b.label), [
      PrivacyConsentScreen.termsLabel,
      PrivacyConsentScreen.dataLabel,
      PrivacyConsentScreen.remindersLabel,
    ]);
    expect(boxes.every((b) => b.value == false), isTrue);
    expect(_agree(tester).onPressed, isNull);
  });

  testWidgets('Agree waits for both required boxes', (tester) async {
    await _pumpConsent(tester);
    await _tick(tester, PrivacyConsentScreen.termsLabel);
    expect(_agree(tester).onPressed, isNull);
    await _tick(tester, PrivacyConsentScreen.remindersLabel);
    expect(_agree(tester).onPressed, isNull, reason: 'reminders are optional');
    await _tick(tester, PrivacyConsentScreen.dataLabel);
    expect(_agree(tester).onPressed, isNotNull);
    await _tick(tester, PrivacyConsentScreen.termsLabel);
    expect(_agree(tester).onPressed, isNull);
  });

  testWidgets('agreed without reminders: Home, nothing scheduled', (
    tester,
  ) async {
    final reminders = SilentStudyReminders();
    final container = await _pumpConsent(tester, reminders: reminders);
    await _tick(tester, PrivacyConsentScreen.termsLabel);
    await _tick(tester, PrivacyConsentScreen.dataLabel);
    await _agreeAndContinue(tester);

    expect(container.read(sessionProvider), SessionStatus.ready);
    expect(find.byType(HomeDashboardScreen), findsOneWidget);
    expect(reminders.scheduled, isNull);
    final saved = await container
        .read(profileRepositoryProvider)
        .fetchOnboardingPrefs();
    expect(saved.consentedAt, isNotNull);
    expect(saved.studyReminders, isFalse);
    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    expect(navigator.canPop(), isFalse, reason: 'cannot go back to onboarding');
  });

  testWidgets('with reminders the routine is scheduled', (tester) async {
    final reminders = SilentStudyReminders();
    await _pumpConsent(tester, reminders: reminders);
    for (final label in [
      PrivacyConsentScreen.termsLabel,
      PrivacyConsentScreen.dataLabel,
      PrivacyConsentScreen.remindersLabel,
    ]) {
      await _tick(tester, label);
    }
    await _agreeAndContinue(tester);
    expect(reminders.scheduled?.hour, 19);
  });

  testWidgets('the policy link opens the policy page', (tester) async {
    await _pumpConsent(tester);
    await tester.tap(find.text(PrivacyConsentScreen.policyLabel));
    await tester.pumpAndSettle();
    expect(find.byType(LegalScreen), findsOneWidget);
    expect(find.text(LegalDoc.privacy.title), findsOneWidget);
  });

  testWidgets('a failed save shows the alert and stays', (tester) async {
    final container = await _pumpConsent(tester);
    await _tick(tester, PrivacyConsentScreen.termsLabel);
    await _tick(tester, PrivacyConsentScreen.dataLabel);
    // The answers are loaded; from now on every call fails.
    container.updateOverrides([
      fakeConfigProvider.overrideWithValue(
        const FakeConfig(scenario: FakeScenario.error, latency: Duration.zero),
      ),
      initialSessionStatusProvider.overrideWithValue(SessionStatus.onboarding),
    ]);
    await _agreeAndContinue(tester);
    expect(find.text(PrivacyConsentScreen.failureTitle), findsOneWidget);
    expect(find.byType(PrivacyConsentScreen), findsOneWidget);
    expect(container.read(sessionProvider), SessionStatus.onboarding);
  });

  testWidgets('fits 360 wide with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pumpConsent(tester, size: const Size(360, 640));
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
