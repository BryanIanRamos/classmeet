import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/leaderboard.dart';
import '../../../data/models/onboarding_prefs.dart';
import '../../../data/models/profile.dart';
import '../../../data/providers.dart';
import '../../auth/application/session_controller.dart';

/// Settings → Privacy and data (GAP-74): how the student shows on
/// rankings, when they consented, a copy of their data asked for, and
/// what failed.
final class PrivacyState {
  const PrivacyState({
    required this.user,
    required this.visibility,
    this.consentedAt,
    this.copyRequested = false,
    this.busy = false,
    this.failure,
  });

  final UserProfile user;
  final RankingVisibility visibility;
  final DateTime? consentedAt;
  final bool copyRequested;

  /// A copy or a deletion is under way.
  final bool busy;
  final String? failure;

  PrivacyState copyWith({
    RankingVisibility? visibility,
    bool? copyRequested,
    bool? busy,
    String? Function()? failure,
  }) => PrivacyState(
    user: user,
    visibility: visibility ?? this.visibility,
    consentedAt: consentedAt,
    copyRequested: copyRequested ?? this.copyRequested,
    busy: busy ?? this.busy,
    failure: failure == null ? this.failure : failure(),
  );
}

class PrivacyController extends AsyncNotifier<PrivacyState> {
  static const saveFailed = "Your ranking choice didn't save. Try again.";
  static const copyFailed = "We couldn't ask for your copy. Try again.";
  static const deleteFailed = "Your account wasn't deleted. Try again.";

  @override
  Future<PrivacyState> build() async {
    final profiles = ref.watch(profileRepositoryProvider);
    final results = await Future.wait<Object?>([
      profiles.fetchProfile(),
      profiles.fetchRankingVisibility(),
      profiles.fetchOnboardingPrefs(),
    ]);
    return PrivacyState(
      user: results[0]! as UserProfile,
      visibility: results[1]! as RankingVisibility,
      consentedAt: (results[2]! as OnboardingPrefs).consentedAt,
    );
  }

  /// Saves at once; a failed save puts the old choice back.
  Future<void> setVisibility(RankingVisibility visibility) async {
    final current = state.value;
    if (current == null || current.visibility == visibility) return;
    state = AsyncData(
      current.copyWith(visibility: visibility, failure: () => null),
    );
    try {
      await ref
          .read(profileRepositoryProvider)
          .saveRankingVisibility(visibility);
    } on Object {
      if (ref.mounted) {
        state = AsyncData(current.copyWith(failure: () => saveFailed));
      }
    }
  }

  Future<void> requestCopy() async {
    final current = state.value;
    if (current == null || current.busy) return;
    state = AsyncData(current.copyWith(busy: true, failure: () => null));
    try {
      await ref.read(profileRepositoryProvider).requestDataCopy();
      if (ref.mounted) {
        state = AsyncData(current.copyWith(copyRequested: true));
      }
    } on Object {
      if (ref.mounted) {
        state = AsyncData(current.copyWith(failure: () => copyFailed));
      }
    }
  }

  /// Deletes the account and signs out; false when it failed.
  Future<bool> deleteAccount() async {
    final current = state.value;
    if (current == null || current.busy) return false;
    state = AsyncData(current.copyWith(busy: true, failure: () => null));
    // Read before the awaits: signing out moves the router away.
    final profiles = ref.read(profileRepositoryProvider);
    final auth = ref.read(authRepositoryProvider);
    final session = ref.read(sessionProvider.notifier);
    try {
      await profiles.deleteAccount();
      await auth.logOut();
    } on Object {
      if (ref.mounted) {
        state = AsyncData(current.copyWith(failure: () => deleteFailed));
      }
      return false;
    }
    session.signOut();
    return true;
  }

  void dismissFailure() {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(failure: () => null));
  }
}

final privacyProvider =
    AsyncNotifierProvider.autoDispose<PrivacyController, PrivacyState>(
      PrivacyController.new,
    );
