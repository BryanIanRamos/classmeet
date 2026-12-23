import 'onboarding_prefs.dart';

/// The signed-in user (3.1, 8, 133).
final class UserProfile {
  const UserProfile({
    required this.id,
    required this.username,
    required this.email,
    required this.nickname,
    this.avatarAsset,
    required this.programLabel,
    required this.schoolShort,
    this.yearLevel,
  });

  final String id;

  /// Chosen at sign-up instead of a full name, and shown everywhere the
  /// design shows the user's name: the Home greeting, comments and the
  /// ranking "Display name" option (D-19).
  final String username;
  final String email;

  /// Leaderboard nickname, e.g. "Owl_4821" (133).
  final String nickname;

  /// The profile picture: an `assets/` image (the samples) or a photo on
  /// this device (Edit profile); null shows the username's initial.
  final String? avatarAsset;

  /// e.g. "BSIT 2A" (8).
  final String programLabel;

  /// e.g. "CSU" (8).
  final String schoolShort;
  final YearLevel? yearLevel;

  /// The longest username (Edit profile).
  static const maxUsernameLength = 20;

  /// The longest program and section ("BSIT 2A").
  static const maxProgramLength = 20;

  UserProfile copyWith({
    String? id,
    String? username,
    String? email,
    String? nickname,
    String? Function()? avatarAsset,
    String? programLabel,
    String? schoolShort,
    YearLevel? yearLevel,
  }) {
    return UserProfile(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      nickname: nickname ?? this.nickname,
      avatarAsset: avatarAsset == null ? this.avatarAsset : avatarAsset(),
      programLabel: programLabel ?? this.programLabel,
      schoolShort: schoolShort ?? this.schoolShort,
      yearLevel: yearLevel ?? this.yearLevel,
    );
  }
}

/// A person row in search results (12).
final class PersonSummary {
  const PersonSummary({
    required this.id,
    required this.name,
    required this.programLabel,
    this.schoolName,
    this.avatarAsset,
  });

  final String id;
  final String name;

  /// e.g. "BSIT - II".
  final String programLabel;
  final String? schoolName;
  final String? avatarAsset;

  PersonSummary copyWith({
    String? id,
    String? name,
    String? programLabel,
    String? schoolName,
    String? avatarAsset,
  }) {
    return PersonSummary(
      id: id ?? this.id,
      name: name ?? this.name,
      programLabel: programLabel ?? this.programLabel,
      schoolName: schoolName ?? this.schoolName,
      avatarAsset: avatarAsset ?? this.avatarAsset,
    );
  }
}

/// What a badge on the profile stands for (PP1); picks its glyph.
enum BadgeKind { comeback, helper, examReady, mistakeFixer }

/// A badge on the profile (PP1 "Comeback · +20 on a retake"). Badges reward
/// growth and helping, not time spent; one not [earned] yet shows greyed.
final class ProfileBadge {
  const ProfileBadge({
    required this.id,
    required this.title,
    required this.caption,
    required this.kind,
    this.earned = true,
  });

  final String id;
  final String title;

  /// What earned it, or what earns it ("50 fixed").
  final String caption;
  final BadgeKind kind;
  final bool earned;

  ProfileBadge copyWith({
    String? id,
    String? title,
    String? caption,
    BadgeKind? kind,
    bool? earned,
  }) => ProfileBadge(
    id: id ?? this.id,
    title: title ?? this.title,
    caption: caption ?? this.caption,
    kind: kind ?? this.kind,
    earned: earned ?? this.earned,
  );
}

/// The profile's numbers and badges (PP1): reviewers made, best streak, who
/// the student's work helped, and the badges.
final class ProfileSummary {
  const ProfileSummary({
    this.reviewersShared = 0,
    this.reviewersPrivate = 0,
    this.bestStreakDays = 0,
    this.helpedClassmates = 0,
    this.topReviewer,
    this.topReviewerStudents = 0,
    this.topReviewerHelped = 0,
    this.helpfulMarks = 0,
    this.badges = const [],
  });

  /// "14 shared · 3 private" (reviewers and quizzes).
  final int reviewersShared;
  final int reviewersPrivate;

  /// "21 days · Best streak".
  final int bestStreakDays;

  /// "Your reviewers helped 86 classmates".
  final int helpedClassmates;

  /// The reviewer that helped most ("Number Systems Reviewer · 41 students
  /// · 12 said it helped"); null before any.
  final String? topReviewer;
  final int topReviewerStudents;
  final int topReviewerHelped;

  /// "Your comments were marked helpful 58 times".
  final int helpfulMarks;
  final List<ProfileBadge> badges;

  ProfileSummary copyWith({
    int? reviewersShared,
    int? reviewersPrivate,
    int? bestStreakDays,
    int? helpedClassmates,
    String? topReviewer,
    int? topReviewerStudents,
    int? topReviewerHelped,
    int? helpfulMarks,
    List<ProfileBadge>? badges,
  }) => ProfileSummary(
    reviewersShared: reviewersShared ?? this.reviewersShared,
    reviewersPrivate: reviewersPrivate ?? this.reviewersPrivate,
    bestStreakDays: bestStreakDays ?? this.bestStreakDays,
    helpedClassmates: helpedClassmates ?? this.helpedClassmates,
    topReviewer: topReviewer ?? this.topReviewer,
    topReviewerStudents: topReviewerStudents ?? this.topReviewerStudents,
    topReviewerHelped: topReviewerHelped ?? this.topReviewerHelped,
    helpfulMarks: helpfulMarks ?? this.helpfulMarks,
    badges: badges ?? this.badges,
  );
}
