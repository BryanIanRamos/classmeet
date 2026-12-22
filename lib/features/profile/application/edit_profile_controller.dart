import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/catalog.dart';
import '../../../data/models/onboarding_prefs.dart';
import '../../../data/models/profile.dart';
import '../../../data/providers.dart';
import 'profile_providers.dart';

/// Edit profile (GAP-72, no frame; Settings → Account opens it too): the
/// profile as stored, the student's changes, the schools to pick from, and
/// a save under way or failed.
final class EditProfileState {
  const EditProfileState({
    required this.saved,
    required this.draft,
    required this.schools,
    this.saving = false,
    this.showErrors = false,
    this.failure,
  });

  final UserProfile saved;
  final UserProfile draft;
  final List<School> schools;
  final bool saving;

  /// The field errors show once a save was tried with one.
  final bool showErrors;

  /// What didn't save, for an alert; null when nothing failed.
  final String? failure;

  static const usernameShort = 'Username needs at least 3 characters';
  static const usernameLong =
      'Username fits ${UserProfile.maxUsernameLength} characters';
  static const programEmpty = 'Enter your program and section';
  static const programLong =
      'Program fits ${UserProfile.maxProgramLength} characters';

  /// What is wrong with the username, or null.
  String? get usernameError {
    final name = draft.username.trim();
    if (name.length < 3) return usernameShort;
    if (name.length > UserProfile.maxUsernameLength) return usernameLong;
    return null;
  }

  /// What is wrong with the program and section, or null.
  String? get programError {
    final program = draft.programLabel.trim();
    if (program.isEmpty) return programEmpty;
    if (program.length > UserProfile.maxProgramLength) return programLong;
    return null;
  }

  bool get valid => usernameError == null && programError == null;

  /// Whether the draft differs from what is stored.
  bool get changed =>
      draft.username.trim() != saved.username ||
      draft.programLabel.trim() != saved.programLabel ||
      draft.schoolShort != saved.schoolShort ||
      draft.yearLevel != saved.yearLevel ||
      draft.avatarAsset != saved.avatarAsset;

  /// The school picked, by its short name; null when the stored one is not
  /// in the list.
  School? get school {
    for (final s in schools) {
      if (shortOf(s) == draft.schoolShort) return s;
    }
    return null;
  }

  /// How a school reads after the program ("CSU").
  static String shortOf(School school) => school.shortName ?? school.name;

  EditProfileState copyWith({
    UserProfile? saved,
    UserProfile? draft,
    bool? saving,
    bool? showErrors,
    String? Function()? failure,
  }) => EditProfileState(
    saved: saved ?? this.saved,
    draft: draft ?? this.draft,
    schools: schools,
    saving: saving ?? this.saving,
    showErrors: showErrors ?? this.showErrors,
    failure: failure == null ? this.failure : failure(),
  );
}

/// Edits the student's profile. Changes stay in the draft until [save].
class EditProfileController extends AsyncNotifier<EditProfileState> {
  static const saveFailed = "Your profile didn't save. Try again.";

  @override
  Future<EditProfileState> build() async {
    final results = await Future.wait<Object>([
      ref.watch(profileRepositoryProvider).fetchProfile(),
      ref.watch(catalogRepositoryProvider).fetchSchools(),
    ]);
    final user = results[0] as UserProfile;
    return EditProfileState(
      saved: user,
      draft: user,
      schools: results[1] as List<School>,
    );
  }

  void _update(UserProfile Function(UserProfile) change) {
    final current = state.value;
    if (current == null || current.saving) return;
    state = AsyncData(current.copyWith(draft: change(current.draft)));
  }

  void setUsername(String name) => _update((u) => u.copyWith(username: name));

  void setProgram(String program) =>
      _update((u) => u.copyWith(programLabel: program));

  void setSchool(School school) =>
      _update((u) => u.copyWith(schoolShort: EditProfileState.shortOf(school)));

  void setYearLevel(YearLevel level) =>
      _update((u) => u.copyWith(yearLevel: level));

  /// Uses the photo at [path], or none (the initial shows).
  void setPhoto(String? path) =>
      _update((u) => u.copyWith(avatarAsset: () => path));

  void dismissFailure() {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(failure: () => null));
  }

  /// Saves the draft and says whether it went. A draft with a field error
  /// is not sent; the errors show instead.
  Future<bool> save() async {
    final current = state.value;
    if (current == null || current.saving) return false;
    if (!current.valid) {
      state = AsyncData(current.copyWith(showErrors: true));
      return false;
    }
    final busy = current.copyWith(saving: true, failure: () => null);
    state = AsyncData(busy);
    try {
      final saved = await ref
          .read(profileRepositoryProvider)
          .saveProfile(current.draft);
      ref
        ..invalidate(profileProvider)
        ..invalidate(profilePageProvider)
        ..invalidate(settingsPageProvider);
      if (!ref.mounted) return true;
      state = AsyncData(
        busy.copyWith(saved: saved, draft: saved, saving: false),
      );
      return true;
    } on Object {
      if (ref.mounted) {
        state = AsyncData(
          busy.copyWith(saving: false, failure: () => saveFailed),
        );
      }
      return false;
    }
  }
}

final editProfileProvider =
    AsyncNotifierProvider.autoDispose<EditProfileController, EditProfileState>(
      EditProfileController.new,
    );
