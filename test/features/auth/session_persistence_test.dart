import 'package:classmeet/app.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/local/device_prefs.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:classmeet/features/home/presentation/screens/home_dashboard_screen.dart';
import 'package:classmeet/features/onboarding/presentation/screens/academic_profile_screen.dart';
import 'package:classmeet/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The session survives a restart (D-22): [SessionController] saves every
/// change in the device prefs and the next launch starts from it.
void main() {
  ProviderContainer containerWith(MemoryDevicePrefs prefs) {
    final container = ProviderContainer(
      overrides: [
        devicePrefsProvider.overrideWithValue(prefs),
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    return container;
  }

  group('the launch status', () {
    for (final (saved, expected) in <(Object?, SessionStatus)>[
      (null, SessionStatus.signedOut),
      ('signedOut', SessionStatus.signedOut),
      ('onboarding', SessionStatus.onboarding),
      ('ready', SessionStatus.ready),
      ('someFutureStatus', SessionStatus.signedOut),
      (true, SessionStatus.signedOut),
    ]) {
      test('saved $saved starts ${expected.name}', () {
        final prefs = MemoryDevicePrefs({PrefKeys.sessionStatus: ?saved});
        expect(containerWith(prefs).read(sessionProvider), expected);
      });
    }
  });

  test('every change is saved, and a new launch starts from it', () async {
    final prefs = MemoryDevicePrefs();
    final first = containerWith(prefs);
    final session = first.read(sessionProvider.notifier);
    expect(first.read(sessionProvider), SessionStatus.signedOut);
    expect(prefs.values, isEmpty, reason: 'nothing changed yet');

    session.signedUp();
    expect(prefs.getString(PrefKeys.sessionStatus), 'onboarding');
    expect(
      containerWith(prefs).read(sessionProvider),
      SessionStatus.onboarding,
    );

    session.finishOnboarding();
    expect(prefs.getString(PrefKeys.sessionStatus), 'ready');
    expect(containerWith(prefs).read(sessionProvider), SessionStatus.ready);

    session.signOut();
    expect(prefs.getString(PrefKeys.sessionStatus), 'signedOut');
    expect(containerWith(prefs).read(sessionProvider), SessionStatus.signedOut);
  });

  test('a log in without remember me is not kept (AP1)', () {
    final prefs = MemoryDevicePrefs({PrefKeys.sessionStatus: 'signedOut'});
    final session = containerWith(prefs).read(sessionProvider.notifier);
    session.signedIn(remember: false);
    expect(prefs.getString(PrefKeys.sessionStatus), 'signedOut');
    expect(containerWith(prefs).read(sessionProvider), SessionStatus.signedOut);

    // Signing out and in again with remember me keeps it.
    session
      ..signOut()
      ..signedIn();
    expect(prefs.getString(PrefKeys.sessionStatus), 'ready');
    expect(containerWith(prefs).read(sessionProvider), SessionStatus.ready);
  });

  test('a new sign up is kept again after an unkept log in', () {
    final prefs = MemoryDevicePrefs();
    final session = containerWith(prefs).read(sessionProvider.notifier);
    session.signedIn(remember: false);
    expect(prefs.getString(PrefKeys.sessionStatus), 'signedOut');
    session
      ..signOut()
      ..signedUp();
    expect(prefs.getString(PrefKeys.sessionStatus), 'onboarding');
  });

  group('the app opens where the last session stopped', () {
    Future<void> launch(WidgetTester tester, String? saved) async {
      final container = containerWith(
        MemoryDevicePrefs({PrefKeys.sessionStatus: ?saved}),
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const ClassMeetApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('first launch: the splash', (tester) async {
      await launch(tester, null);
      expect(find.byType(SplashScreen), findsOneWidget);
    });

    testWidgets('mid-onboarding: the academic profile step', (tester) async {
      await launch(tester, 'onboarding');
      expect(find.byType(AcademicProfileScreen), findsOneWidget);
    });

    testWidgets('signed in and onboarded: Home', (tester) async {
      await launch(tester, 'ready');
      expect(find.byType(HomeDashboardScreen), findsOneWidget);
    });
  });
}
