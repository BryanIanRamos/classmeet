import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/env.dart';
import '../../../data/local/device_prefs.dart';
import '../../../data/providers.dart';

/// Where the user is in the sign-up journey. The router's onboarding gate
/// reads it: only [ready] users reach the tabs and detail flows.
enum SessionStatus {
  /// Not signed in: the app opens on the splash and welcome screens.
  signedOut,

  /// Signed up, but the onboarding steps (96–99) are not finished.
  onboarding,

  /// Signed in and onboarded.
  ready,
}

/// The status the app starts with. A normal launch picks up where the last
/// session stopped ([SessionController] keeps it on the device, D-22), and
/// starts signed out the first time or when the saved value is unknown.
/// Launching one screen for review with `--dart-define=INITIAL_ROUTE=<route>`
/// starts [SessionStatus.ready], so any screen opens directly. Tests
/// override this provider, or seed `devicePrefsProvider`.
final initialSessionStatusProvider = Provider<SessionStatus>((ref) {
  if (Env.initialRoute != '/') return SessionStatus.ready;
  final saved = ref
      .watch(devicePrefsProvider)
      .getString(PrefKeys.sessionStatus);
  return SessionStatus.values.asNameMap()[saved] ?? SessionStatus.signedOut;
});

/// The current [SessionStatus]. The auth repository (task 3.6) will drive it;
/// until then the onboarding screens call these methods directly. Every
/// change is saved on the device, so the next launch opens where this one
/// stopped (signed out on the splash, mid-onboarding on step 96, ready on
/// Home).
final sessionProvider = NotifierProvider<SessionController, SessionStatus>(
  SessionController.new,
);

class SessionController extends Notifier<SessionStatus> {
  /// Whether this session is kept on the device: false after a log in
  /// without "Remember me" (AP1), so the next launch opens signed out.
  bool _kept = true;

  @override
  SessionStatus build() {
    listenSelf((previous, next) {
      if (previous == null || previous == next) return;
      unawaited(_save(_kept ? next : SessionStatus.signedOut));
    });
    return ref.watch(initialSessionStatusProvider);
  }

  Future<void> _save(SessionStatus status) {
    final prefs = ref.read(devicePrefsProvider);
    return writeOrReport(
      () => prefs.setString(PrefKeys.sessionStatus, status.name),
      what: 'the session status',
    );
  }

  /// Sign up finished (3.1): the onboarding steps come next.
  void signedUp() {
    _kept = true;
    state = SessionStatus.onboarding;
  }

  /// Log in with an onboarded account. Without [remember] ("Remember me",
  /// AP1) the session lasts until the app closes: the device keeps it signed
  /// out.
  void signedIn({bool remember = true}) {
    _kept = remember;
    state = SessionStatus.ready;
  }

  /// The last onboarding step (99) finished.
  void finishOnboarding() => state = SessionStatus.ready;

  void signOut() {
    _kept = true;
    state = SessionStatus.signedOut;
  }
}
