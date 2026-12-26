import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/clock.dart';
import '../core/env.dart';
import 'device/code_scanner.dart';
import 'device/home_screen_widgets.dart';
import 'device/note_picker.dart';
import 'device/sound_player.dart';
import 'device/speech_engine.dart';
import 'device/study_reminders.dart';
import 'fakes/fake_ai_repository.dart';
import 'fakes/fake_attempt_repository.dart';
import 'fakes/fake_auth_repository.dart';
import 'fakes/fake_catalog_repository.dart';
import 'fakes/fake_class_repository.dart';
import 'fakes/fake_classroom_repository.dart';
import 'fakes/fake_comment_repository.dart';
import 'fakes/fake_config.dart';
import 'fakes/fake_create_repository.dart';
import 'fakes/fake_download_repository.dart';
import 'fakes/fake_flashcard_repository.dart';
import 'fakes/fake_friends_repository.dart';
import 'fakes/fake_game_repository.dart';
import 'fakes/fake_group_repository.dart';
import 'fakes/fake_leaderboard_repository.dart';
import 'fakes/fake_mascot_repository.dart';
import 'fakes/fake_material_repository.dart';
import 'fakes/fake_me.dart';
import 'fakes/fake_mistake_repository.dart';
import 'fakes/fake_notification_repository.dart';
import 'fakes/fake_people_repository.dart';
import 'fakes/fake_profile_repository.dart';
import 'fakes/fake_quest_repository.dart';
import 'fakes/fake_quiz_repository.dart';
import 'fakes/fake_reader_repository.dart';
import 'fakes/fake_review_center_repository.dart';
import 'fakes/fake_rush_room_repository.dart';
import 'fakes/fake_search_repository.dart';
import 'fakes/fake_sharing_repository.dart';
import 'fakes/fake_study_log.dart';
import 'fakes/fake_study_plan_repository.dart';
import 'fakes/fake_wallet_repository.dart';
import 'fakes/fake_work_feedback_repository.dart';
import 'fakes/samples/class_samples.dart' show joinableClassCode;
import 'local/device_prefs.dart';
import 'repositories/ai_repository.dart';
import 'repositories/attempt_repository.dart';
import 'repositories/auth_repository.dart';
import 'repositories/catalog_repository.dart';
import 'repositories/class_repository.dart';
import 'repositories/classroom_repository.dart';
import 'repositories/comment_repository.dart';
import 'repositories/create_repository.dart';
import 'repositories/download_repository.dart';
import 'repositories/flashcard_repository.dart';
import 'repositories/friends_repository.dart';
import 'repositories/game_repository.dart';
import 'repositories/group_repository.dart';
import 'repositories/leaderboard_repository.dart';
import 'repositories/mascot_repository.dart';
import 'repositories/material_repository.dart';
import 'repositories/mistake_repository.dart';
import 'repositories/notification_repository.dart';
import 'repositories/people_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/quest_repository.dart';
import 'repositories/quiz_repository.dart';
import 'repositories/reader_repository.dart';
import 'repositories/review_center_repository.dart';
import 'repositories/rush_room_repository.dart';
import 'repositories/search_repository.dart';
import 'repositories/sharing_repository.dart';
import 'repositories/study_plan_repository.dart';
import 'repositories/wallet_repository.dart';
import 'repositories/work_feedback_repository.dart';

/// The one place where screens meet data (D-02, D-18).
///
/// Features read repositories only through these providers and never import
/// `lib/data/fakes/`. Today every provider builds a fake with sample data, so
/// the app runs and tests without any server. A backend later swaps the
/// bodies here for remote implementations (Phase 11); screens stay as they
/// are. Tests override [fakeConfigProvider] (e.g. `FakeConfig.instant`, or
/// the empty and error scenarios) or a single repository provider.
final fakeConfigProvider = Provider<FakeConfig>((ref) => FakeConfig.fromEnv());

/// Settings and flags kept on this device (D-22). `main` overrides it with
/// the shared_preferences store; the default keeps them in memory, so tests
/// and renders start clean (override it with a seeded [MemoryDevicePrefs]).
final devicePrefsProvider = Provider<DevicePrefs>((ref) => MemoryDevicePrefs());

/// Reads Listen's transcripts aloud (10.5). `main` overrides it with the
/// phone's text to speech on Android and iOS; the default is silent, so
/// tests, renders and desktop builds play the transcript's own timing.
final speechEngineProvider = Provider<SpeechEngine>(
  (ref) => const SilentSpeechEngine(),
);

/// Plays the games' sound effects. `main` overrides it with the phone's
/// speaker on Android and iOS; the default is silent (tests, renders, desktop
/// builds).
final soundPlayerProvider = Provider<SoundPlayer>(
  (ref) => const SilentSoundPlayer(),
);

/// The camera and file chooser of Add reviewer (10.3). `main` overrides it
/// with the device's pickers; the default hands out the design's sample
/// files, so tests and renders open nothing. Auto-disposed with the screen
/// that watches it, so the sample names restart on each visit.
final notePickerProvider = Provider.autoDispose<NotePicker>(
  (ref) => SampleNotePicker(),
);

/// The QR camera of Scan class QR (CS1, task 10.4). `main` overrides it with
/// the phone's camera on Android and iOS; the default has none, so tests,
/// renders and desktop builds show the drawn viewfinder.
final codeScannerProvider = Provider<CodeScanner>(
  (ref) => const NoCodeScanner(),
);

/// The weekly study reminders of the routine (99, task 10.6). `main`
/// overrides it with local notifications on Android and iOS; the default
/// schedules nothing (tests, renders, desktop builds, where the plugin cannot
/// schedule), fresh per container.
final studyRemindersProvider = Provider<StudyReminders>(
  (ref) => SilentStudyReminders(),
);

/// The home-screen widgets (13.7). Android's are chosen in `main`; this
/// default shows nothing (tests, renders, desktop and iOS builds), fresh per
/// container.
final homeScreenWidgetsProvider = Provider<HomeScreenWidgets>(
  (ref) => SilentHomeScreenWidgets(),
);

// Home, profile and onboarding.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FakeAuthRepository(_fakeConfig(ref), clock: _clock(ref)),
);

/// What the student answers and finishes while the app runs (D-46): the
/// attempt fake writes it; the planner and leaderboard fakes read it, so
/// progress, mastery, the weekly recap and the student's row are live.
final _studyLog = Provider<FakeStudyLog>((ref) {
  ref.watch(fakeConfigProvider);
  return FakeStudyLog();
});

final _fakeProfile = Provider<FakeProfileRepository>(
  (ref) => FakeProfileRepository(_fakeConfig(ref), clock: _clock(ref)),
);
final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ref.watch(_fakeProfile),
);

/// The signed-in student for the other fakes (D-46): the profile fake's,
/// read on each call, so Edit profile shows everywhere the student is named.
MeOf _me(Ref ref) {
  final profile = ref.watch(_fakeProfile);
  return () => profile.current;
}

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => FakeCatalogRepository(_fakeConfig(ref), clock: _clock(ref)),
);
final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) => FakeWalletRepository(_fakeConfig(ref), clock: _clock(ref)),
);
final questRepositoryProvider = Provider<QuestRepository>(
  (ref) => FakeQuestRepository(_fakeConfig(ref), clock: _clock(ref)),
);
final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => FakeNotificationRepository(_fakeConfig(ref), clock: _clock(ref)),
);
final searchRepositoryProvider = Provider<SearchRepository>(
  (ref) => FakeSearchRepository(_fakeConfig(ref), clock: _clock(ref)),
);
final classRepositoryProvider = Provider<ClassRepository>(
  (ref) => FakeClassRepository(_fakeConfig(ref), clock: _clock(ref)),
);
final classroomRepositoryProvider = Provider<ClassroomRepository>(
  (ref) => FakeClassroomRepository(_fakeConfig(ref), clock: _clock(ref)),
);

/// The class code "Try sample code" on Scan class QR (CS1) uses, standing in
/// for a scan until the camera arrives (10.4).
final sampleClassCodeProvider = Provider<String>((ref) => joinableClassCode);

/// The review centers the student is in (CF7).
final reviewCenterRepositoryProvider = Provider<ReviewCenterRepository>(
  (ref) => FakeReviewCenterRepository(_fakeConfig(ref), clock: _clock(ref)),
);
final studyPlanRepositoryProvider = Provider<StudyPlanRepository>(
  (ref) => FakeStudyPlanRepository(
    _fakeConfig(ref),
    clock: _clock(ref),
    log: ref.watch(_studyLog),
  ),
);

// Friends and sharing (v2 CF8–CF16).
final friendsRepositoryProvider = Provider<FriendsRepository>(
  (ref) => FakeFriendsRepository(_fakeConfig(ref)),
);
final groupRepositoryProvider = Provider<GroupRepository>(
  (ref) => FakeGroupRepository(_fakeConfig(ref), clock: _clock(ref)),
);
final sharingRepositoryProvider = Provider<SharingRepository>(
  (ref) =>
      FakeSharingRepository(_fakeConfig(ref), clock: _clock(ref), me: _me(ref)),
);

/// Public profiles and following (D-35); the student's own works are what
/// the sharing fake shares beyond Private (D-43).
final peopleRepositoryProvider = Provider<PeopleRepository>((ref) {
  final sharing = ref.watch(sharingRepositoryProvider);
  return FakePeopleRepository(
    _fakeConfig(ref),
    myWorks: sharing is FakeSharingRepository ? () => sharing.myWorks : null,
    me: _me(ref),
  );
});

/// Likes and comments on shared work (D-43). The student's own work is
/// what the sharing fake shares beyond Private.
final workFeedbackRepositoryProvider = Provider<WorkFeedbackRepository>((ref) {
  final sharing = ref.watch(sharingRepositoryProvider);
  return FakeWorkFeedbackRepository(
    _fakeConfig(ref),
    myWorks: sharing is FakeSharingRepository ? () => sharing.myWorks : null,
    clock: _clock(ref),
    me: _me(ref),
  );
});

/// Owl mascots (D-44). Study points from the wallet fake unlock pieces.
final mascotRepositoryProvider = Provider<MascotRepository>((ref) {
  final wallet = ref.watch(walletRepositoryProvider);
  return FakeMascotRepository(
    _fakeConfig(ref),
    studyPoints: wallet is FakeWalletRepository
        ? () => wallet.studyPoints
        : null,
  );
});

// Study. The AI fake spends talons from the shared wallet.
// "Create flashcards" writes a new deck into the shared flashcard and
// material fakes, so the Study screens see it; a written reviewer (D-41)
// writes its sections into the shared reader fake, so the reader serves it.
final _fakeReader = Provider<FakeReaderRepository>(
  (ref) => FakeReaderRepository(_fakeConfig(ref)),
);
final _fakeMaterials = Provider<FakeMaterialRepository>(
  (ref) => FakeMaterialRepository(
    _fakeConfig(ref),
    clock: _clock(ref),
    reader: ref.watch(_fakeReader),
    me: _me(ref),
  ),
);
final _fakeFlashcards = Provider<FakeFlashcardRepository>(
  (ref) => FakeFlashcardRepository(_fakeConfig(ref)),
);
final materialRepositoryProvider = Provider<MaterialRepository>(
  (ref) => ref.watch(_fakeMaterials),
);
final readerRepositoryProvider = Provider<ReaderRepository>(
  (ref) => ref.watch(_fakeReader),
);
final flashcardRepositoryProvider = Provider<FlashcardRepository>(
  (ref) => ref.watch(_fakeFlashcards),
);
final aiRepositoryProvider = Provider<AiRepository>(
  (ref) => FakeAiRepository(
    _fakeConfig(ref),
    wallet: ref.watch(walletRepositoryProvider),
  ),
);
final downloadRepositoryProvider = Provider<DownloadRepository>(
  (ref) => FakeDownloadRepository(
    _fakeConfig(ref),
    prefs: ref.watch(devicePrefsProvider),
  ),
);

// Play and create. Attempts and quiz generation write into the shared quiz
// and mistake fakes (and the wallet), so the Play screens see the results.
final _fakeQuizzes = Provider<FakeQuizRepository>(
  (ref) => FakeQuizRepository(_fakeConfig(ref)),
);
final _fakeMistakes = Provider<FakeMistakeRepository>(
  (ref) => FakeMistakeRepository(_fakeConfig(ref)),
);
final quizRepositoryProvider = Provider<QuizRepository>(
  (ref) => ref.watch(_fakeQuizzes),
);
final attemptRepositoryProvider = Provider<AttemptRepository>(
  (ref) => FakeAttemptRepository(
    _fakeConfig(ref),
    clock: _clock(ref),
    quizzes: ref.watch(_fakeQuizzes),
    mistakes: ref.watch(_fakeMistakes),
    wallet: ref.watch(walletRepositoryProvider),
    log: ref.watch(_studyLog),
  ),
);
final commentRepositoryProvider = Provider<CommentRepository>(
  (ref) =>
      FakeCommentRepository(_fakeConfig(ref), clock: _clock(ref), me: _me(ref)),
);
final leaderboardRepositoryProvider = Provider<LeaderboardRepository>((ref) {
  final profile = ref.watch(_fakeProfile);
  return FakeLeaderboardRepository(
    _fakeConfig(ref),
    log: ref.watch(_studyLog),
    me: () => profile.current,
    visibility: () => profile.visibility,
  );
});
final mistakeRepositoryProvider = Provider<MistakeRepository>(
  (ref) => ref.watch(_fakeMistakes),
);

/// The Streak Run best score (PP6, PP7).
final gameRepositoryProvider = Provider<GameRepository>(
  (ref) => FakeGameRepository(_fakeConfig(ref)),
);

/// Semester Rush rooms (D-36): online rooms, played by the fake's sample
/// people until the backend. Tests override it with a fake whose waits
/// return at once.
final rushRoomRepositoryProvider = Provider<RushRoomRepository>(
  (ref) => FakeRushRoomRepository(_fakeConfig(ref), me: _me(ref)),
);
final createRepositoryProvider = Provider<CreateRepository>(
  (ref) => FakeCreateRepository(
    _fakeConfig(ref),
    quizzes: ref.watch(_fakeQuizzes),
    wallet: ref.watch(walletRepositoryProvider),
    materials: ref.watch(_fakeMaterials),
    flashcards: ref.watch(_fakeFlashcards),
    clock: _clock(ref),
    me: _me(ref),
  ),
);

/// The app clock for a fake repository, so sample times ("2hrs ago",
/// "In 5 days", "Resets at midnight") follow [clockProvider], which tests and
/// renders pin.
DateTime Function() _clock(Ref ref) => ref.watch(clockProvider);

/// The fake config for a fake repository. Refuses `DATA_SOURCE=remote`:
/// there is no backend yet (D-18).
FakeConfig _fakeConfig(Ref ref) {
  _requireFakeSource();
  return ref.watch(fakeConfigProvider);
}

void _requireFakeSource() {
  if (Env.dataSource != 'fake') {
    throw UnsupportedError(
      'DATA_SOURCE=${Env.dataSource}: no backend yet (D-18, Phase 11)',
    );
  }
}
