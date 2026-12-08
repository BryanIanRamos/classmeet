/// Raster image assets with their logical (dp) size.
///
/// Every image is exported at 3x, so its pixel size is exactly 3 × the
/// logical size, and stored as lossless WebP (`tool/png_to_webp.py`, about
/// half a PNG's size with the same pixels; both checked by
/// `dart run tool/check_assets.dart`). Show images with
/// `AppIllustration` at [AppImage.width] × [AppImage.height].
///
/// This file is plain Dart (no Flutter imports) so `tool/check_assets.dart`
/// can read it.
library;

final class AppImage {
  const AppImage(
    this.path, {
    required this.width,
    required this.height,
    this.provisional = false,
  });

  /// Asset path, relative to the project root.
  final String path;

  /// Logical width in dp.
  final double width;

  /// Logical height in dp.
  final double height;

  /// A placeholder taken from an early 2x Figma export. It gets re-exported
  /// at 3x with confirmed logical sizes in task 1.7. Until then the size
  /// check only warns.
  final bool provisional;
}

abstract final class AppImages {
  // common
  static const avatar = AppImage(
    'assets/images/common/avatar.webp',
    width: 32,
    height: 32,
    provisional: true,
  );
  static const bgPattern = AppImage(
    'assets/images/common/bg_pattern.webp',
    width: 268,
    height: 512,
    provisional: true,
  );
  static const coin = AppImage(
    'assets/images/common/coin.webp',
    width: 217,
    height: 217,
    provisional: true,
  );

  // home
  static const owl = AppImage(
    'assets/images/home/owl.webp',
    width: 446.5,
    height: 471,
    provisional: true,
  );
  static const owlBooks = AppImage(
    'assets/images/home/owl_books.webp',
    width: 443.5,
    height: 139,
    provisional: true,
  );

  // home card art (1.8): text-free, Flutter draws the copy on top
  /// hero card: Ollie on books in clouds (Figma 5438:7300, frame 8).
  static const homeHeroProgress = AppImage(
    'assets/images/home/home_hero_progress.webp',
    width: 394,
    height: 189,
  );

  /// streak card: flame in clouds (Figma 5438:7415, frame 8).
  static const homeCardStreak = AppImage(
    'assets/images/home/home_card_streak.webp',
    width: 193,
    height: 106,
  );

  /// talon card: coins in clouds (Figma 5438:8341, frame 8).
  static const homeCardTalons = AppImage(
    'assets/images/home/home_card_talons.webp',
    width: 193,
    height: 106,
  );

  /// "Learn together" banner: Ollie with a magnifier, paper plane
  /// (Figma 5438:9793, frame 13.1).
  static const homeJoinLearnTogether = AppImage(
    'assets/images/home/home_join_learn_together.webp',
    width: 426,
    height: 154,
  );

  /// daily quiz quest card: Sage wave (Figma 5438:10124, frame 14).
  static const homeQuestCardGk = AppImage(
    'assets/images/home/home_quest_card_gk.webp',
    width: 394,
    height: 198,
  );

  /// streak milestone quest card: Plume wave (Figma 5438:10147, frame 14).
  static const homeQuestCardStreak = AppImage(
    'assets/images/home/home_quest_card_streak.webp',
    width: 394,
    height: 198,
  );

  /// survey quest card: Sky wave (Figma 5438:10166, frame 14).
  static const homeQuestCardSurvey = AppImage(
    'assets/images/home/home_quest_card_survey.webp',
    width: 394,
    height: 162,
  );

  /// Flame of the Study Streak hero (SS1, Figma "Flame artwork" 5583:7277).
  static const homeStreakFlame = AppImage(
    'assets/images/home/home_streak_flame.webp',
    width: 122,
    height: 138,
  );

  /// Ollie with a magnifier on the join-class preview (CF1 "LF/Image"
  /// 5567:6529): the image fill's original, fitted to the card's 80 height.
  static const homeJoinPreviewOwl = AppImage(
    'assets/images/home/home_join_preview_owl.webp',
    width: 74,
    height: 80,
  );

  // study card art (1.8): text-free, Flutter draws the copy on top
  /// "Create something new" card: Ollie with a cap and a pointer
  /// (Figma 5442:14604, frames 92, 119, 120).
  static const studyCreateSomethingNew = AppImage(
    'assets/images/study/study_create_something_new.webp',
    width: 402,
    height: 130,
  );

  /// Listen card: Ollie with headphones on books in clouds; the scrubber,
  /// buttons and sentence highlight are left out (Figma 5443:15360, frame 89).
  static const studyListenCard = AppImage(
    'assets/images/study/study_listen_card.webp',
    width: 396,
    height: 394,
  );

  // onboarding
  /// chalkboard layer of the splash scene (Figma 5444:10022, frames 94).
  static const splashBoard = AppImage(
    'assets/images/onboarding/splash_board.webp',
    width: 1023 / 3,
    height: 597 / 3,
  );

  /// Ollie teaching; stacked over the board (Figma 5444:10023, frames 94).
  static const splashOwlTeacher = AppImage(
    'assets/images/onboarding/splash_owl_teacher.webp',
    width: 873 / 3,
    height: 837 / 3,
  );

  /// classroom circle behind both (Figma 5444:10024, frames 94).
  static const splashClassroom = AppImage(
    'assets/images/onboarding/splash_classroom.webp',
    width: 1278 / 3,
    height: 1278 / 3,
  );

  /// sunny sky and clouds (vector, wider than the frame: clip) (Figma 5444:10035, frames 95).
  static const welcomeSky = AppImage(
    'assets/images/onboarding/welcome_sky.webp',
    width: 2299 / 3,
    height: 2759 / 3,
  );

  /// winking Ollie with sparkles (Figma 5444:10061, frames 95).
  static const welcomeOwl = AppImage(
    'assets/images/onboarding/welcome_owl.webp',
    width: 1101 / 3,
    height: 951 / 3,
  );

  /// Ollie peeking over the form (Figma 5444:10102, frames 3.1).
  static const signupOwl = AppImage(
    'assets/images/onboarding/signup_owl.webp',
    width: 615 / 3,
    height: 471 / 3,
  );

  // create
  /// cloud group (same in 132/133) (Figma 5444:12111, frames 118, 132, 133).
  static const createCelebrateCloudLeft = AppImage(
    'assets/images/create/create_celebrate_cloud_left.webp',
    width: 714 / 3,
    height: 870 / 3,
  );

  /// cloud group (same in 132/133) (Figma 5444:12119, frames 118, 132, 133).
  static const createCelebrateCloudRight = AppImage(
    'assets/images/create/create_celebrate_cloud_right.webp',
    width: 651 / 3,
    height: 919 / 3,
  );

  /// Ollie at a laptop among clouds, on white: the art of "Frame 1265"
  /// without the copy under it (Figma 5444:11887, frame 117; 1.8).
  static const createGenerating = AppImage(
    'assets/images/create/create_generating.webp',
    width: 394,
    height: 160,
  );

  /// happy Ollie, 199.5×165 (Figma 5444:12128, frames 118).
  static const createReadyOwl = AppImage(
    'assets/images/create/create_ready_owl.webp',
    width: 597 / 3,
    height: 492 / 3,
  );

  // play
  /// confetti burst, 768×402 (wider than the frame: clip) (Figma 5453:17150, frames 132, 133).
  static const playConfetti = AppImage(
    'assets/images/play/play_confetti.webp',
    width: 2304 / 3,
    height: 1207 / 3,
  );

  // play card art (1.8): text-free, Flutter draws the copy on top
  /// "Study points" card: the trophy in clouds (Figma 5453:13942, frame 122).
  static const playCardPoints = AppImage(
    'assets/images/play/play_card_points.webp',
    width: 193,
    height: 106,
  );

  /// "Talon credits" card: the coins in clouds (Figma 5453:14870, frame 122).
  static const playCardTalons = AppImage(
    'assets/images/play/play_card_talons.webp',
    width: 193,
    height: 106,
  );

  /// Standard mode card: the books (Figma 5453:15875, frame 122).
  static const playModeStandard = AppImage(
    'assets/images/play/play_mode_standard.webp',
    width: 193,
    height: 101,
  );

  /// Streak Run mode card: the flame (Figma 5453:15958, frame 122).
  static const playModeStreakRun = AppImage(
    'assets/images/play/play_mode_streak_run.webp',
    width: 193,
    height: 101,
  );

  /// Reviewer Quest mode card: the notes (Figma 5453:16010, frame 122).
  static const playModeReviewerQuest = AppImage(
    'assets/images/play/play_mode_reviewer_quest.webp',
    width: 193,
    height: 101,
  );

  /// Quiz Battle mode card: the controller (Figma 5453:16074, frame 122).
  static const playModeQuizBattle = AppImage(
    'assets/images/play/play_mode_quiz_battle.webp',
    width: 193,
    height: 101,
  );

  /// Attempt comparison card: Sprout fade with clouds (Figma 5453:17555,
  /// frames 132, 133).
  static const playAttemptCard = AppImage(
    'assets/images/play/play_attempt_card.webp',
    width: 394,
    height: 118,
  );

  /// cheering Ollie, 197×149 (Figma 5453:17502, frames 132, 133).
  static const playResultsOwl = AppImage(
    'assets/images/play/play_results_owl.webp',
    width: 591 / 3,
    height: 447 / 3,
  );

  /// Every image, for checks and pre-caching.
  static const all = [
    avatar,
    bgPattern,
    coin,
    owl,
    owlBooks,
    homeHeroProgress,
    homeCardStreak,
    homeCardTalons,
    homeJoinLearnTogether,
    homeQuestCardGk,
    homeQuestCardStreak,
    homeQuestCardSurvey,
    homeStreakFlame,
    homeJoinPreviewOwl,
    studyCreateSomethingNew,
    studyListenCard,
    splashBoard,
    splashOwlTeacher,
    splashClassroom,
    welcomeSky,
    welcomeOwl,
    signupOwl,
    createCelebrateCloudLeft,
    createCelebrateCloudRight,
    createGenerating,
    createReadyOwl,
    playCardPoints,
    playCardTalons,
    playModeStandard,
    playModeStreakRun,
    playModeReviewerQuest,
    playModeQuizBattle,
    playAttemptCard,
    playConfetti,
    playResultsOwl,
  ];
}
