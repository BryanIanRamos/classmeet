/// Sharing (v2 Classes and friends, CF10, CF14–CF16; reviewers and owners
/// D-35): what others shared with the student, how the student shares a
/// quiz or reviewer, a shared link's preview and the stats of a quiz the
/// student made.
library;

import 'people.dart';

/// What kind of material was shared; the chips of CF10.
enum SharedKind {
  quiz('Quiz', 'Quizzes', 'question', 'q'),
  reviewer('Reviewer', 'Reviewers', 'page', 'r'),
  flashcards('Flashcards', 'Flashcards', 'card', 'f');

  const SharedKind(this.label, this.plural, this.unit, this.linkPath);

  /// "Quiz from Ara".
  final String label;

  /// The filter chip: "Quizzes".
  final String plural;

  /// What its item count counts: "20 questions", "12 pages", "24 cards".
  final String unit;

  /// The link's path: "classmeet.app/q/7HX2", "classmeet.app/r/R4DS".
  final String linkPath;
}

/// The code at the end of a share link: "7HX2" for "classmeet.app/q/7HX2".
String shareCodeOf(String link) => link.split('/').last;

/// Who can open a shared quiz, from least to most (CF14 "Who can access").
enum ShareAccess {
  private('Private'),
  link('Anyone with link'),
  copy('Can copy'),
  edit('Can edit');

  const ShareAccess(this.label);

  final String label;

  /// CF10's suffix for what the student may do with it: "view only", "can
  /// copy", "can edit"; private items are never listed.
  String get note => switch (this) {
    private || link => 'view only',
    copy => 'can copy',
    edit => 'can edit',
  };
}

/// A friend's challenge: beat their score before it ends.
final class ShareChallenge {
  const ShareChallenge({
    required this.correct,
    required this.total,
    required this.endsAt,
  });

  final int correct;
  final int total;
  final DateTime endsAt;

  ShareChallenge copyWith({int? correct, int? total, DateTime? endsAt}) =>
      ShareChallenge(
        correct: correct ?? this.correct,
        total: total ?? this.total,
        endsAt: endsAt ?? this.endsAt,
      );
}

/// Something shared with the student (CF10).
final class SharedItem {
  const SharedItem({
    required this.id,
    required this.title,
    required this.kind,
    required this.from,
    this.fromClass = false,
    this.detail,
    this.itemCount,
    this.access = ShareAccess.link,
    this.challenge,
    this.targetId,
  });

  final String id;

  /// "DS Midterm Practice"; a challenge's title is built from its score.
  final String title;
  final SharedKind kind;

  /// "Joshua", or the class ("ITE 13") when [fromClass].
  final String from;
  final bool fromClass;

  /// "ITE 13 Week 3".
  final String? detail;

  /// "40 items".
  final int? itemCount;
  final ShareAccess access;
  final ShareChallenge? challenge;

  /// The quiz, reader page or deck it opens; null when it isn't on this
  /// device.
  final String? targetId;

  SharedItem copyWith({
    String? id,
    String? title,
    SharedKind? kind,
    String? from,
    bool? fromClass,
    String? detail,
    int? itemCount,
    ShareAccess? access,
    ShareChallenge? challenge,
    String? targetId,
  }) => SharedItem(
    id: id ?? this.id,
    title: title ?? this.title,
    kind: kind ?? this.kind,
    from: from ?? this.from,
    fromClass: fromClass ?? this.fromClass,
    detail: detail ?? this.detail,
    itemCount: itemCount ?? this.itemCount,
    access: access ?? this.access,
    challenge: challenge ?? this.challenge,
    targetId: targetId ?? this.targetId,
  );
}

/// How the student shares one of their quizzes (CF14) or reviewers (D-35).
final class ShareSettings {
  const ShareSettings({
    required this.itemId,
    this.kind = SharedKind.quiz,
    required this.title,
    required this.classCode,
    required this.itemCount,
    required this.author,
    required this.link,
    this.access = ShareAccess.private,
    this.showRanking = false,
    this.challengeMode = false,
    this.bestCorrect,
  });

  /// The quiz or reviewer.
  final String itemId;
  final SharedKind kind;
  final String title;

  /// "ITE13".
  final String classCode;

  /// Questions of a quiz, pages of a reviewer ([SharedKind.unit]).
  final int itemCount;

  /// "by Bryan".
  final String author;

  /// "classmeet.app/q/7HX2".
  final String link;
  final ShareAccess access;

  /// Quizzes only.
  final bool showRanking;

  /// "Challenge mode: share my 17/20"; quizzes only.
  final bool challengeMode;

  /// The student's best score; null before a first play (no challenge).
  final int? bestCorrect;

  ShareSettings copyWith({
    String? itemId,
    SharedKind? kind,
    String? title,
    String? classCode,
    int? itemCount,
    String? author,
    String? link,
    ShareAccess? access,
    bool? showRanking,
    bool? challengeMode,
    int? bestCorrect,
  }) => ShareSettings(
    itemId: itemId ?? this.itemId,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    classCode: classCode ?? this.classCode,
    itemCount: itemCount ?? this.itemCount,
    author: author ?? this.author,
    link: link ?? this.link,
    access: access ?? this.access,
    showRanking: showRanking ?? this.showRanking,
    challengeMode: challengeMode ?? this.challengeMode,
    bestCorrect: bestCorrect ?? this.bestCorrect,
  );
}

/// A row of a shared quiz's "Top players" (CF15).
final class LinkPlayer {
  const LinkPlayer({
    required this.rank,
    required this.name,
    required this.time,
    required this.correct,
    required this.total,
  });

  final int rank;

  /// A name or a nickname ("Owl_2209"), as each player chose.
  final String name;
  final Duration time;
  final int correct;
  final int total;

  LinkPlayer copyWith({
    int? rank,
    String? name,
    Duration? time,
    int? correct,
    int? total,
  }) => LinkPlayer(
    rank: rank ?? this.rank,
    name: name ?? this.name,
    time: time ?? this.time,
    correct: correct ?? this.correct,
    total: total ?? this.total,
  );
}

/// What a shared quiz or reviewer link shows (CF15, in the app only:
/// INC-53; reviewers and the owner D-35).
final class SharedLinkPreview {
  const SharedLinkPreview({
    required this.code,
    required this.link,
    required this.owner,
    this.kind = SharedKind.quiz,
    required this.itemId,
    required this.title,
    required this.itemCount,
    this.classCode = '',
    this.scoreToBeat,
    this.topPlayers = const [],
  });

  /// "7HX2".
  final String code;

  /// "classmeet.app/q/7HX2".
  final String link;

  /// Who made and shared it: "Bryan challenged you", and the card that
  /// credits them.
  final PersonBrief owner;
  final SharedKind kind;

  /// The quiz or reviewer it opens.
  final String itemId;
  final String title;

  /// Questions of a quiz, pages of a reviewer ([SharedKind.unit]).
  final int itemCount;

  /// "CSC126"; empty when it belongs to no class.
  final String classCode;

  /// "score to beat: 17/20"; null without challenge mode.
  final int? scoreToBeat;

  /// Empty when the sharer hides the ranking.
  final List<LinkPlayer> topPlayers;

  SharedLinkPreview copyWith({
    String? code,
    String? link,
    PersonBrief? owner,
    SharedKind? kind,
    String? itemId,
    String? title,
    int? itemCount,
    String? classCode,
    int? scoreToBeat,
    List<LinkPlayer>? topPlayers,
  }) => SharedLinkPreview(
    code: code ?? this.code,
    link: link ?? this.link,
    owner: owner ?? this.owner,
    kind: kind ?? this.kind,
    itemId: itemId ?? this.itemId,
    title: title ?? this.title,
    itemCount: itemCount ?? this.itemCount,
    classCode: classCode ?? this.classCode,
    scoreToBeat: scoreToBeat ?? this.scoreToBeat,
    topPlayers: topPlayers ?? this.topPlayers,
  );
}

/// A question players miss most (CF16 "Q7 · CPU vs input devices · 38%
/// correct · 24 comments").
final class HardQuestion {
  const HardQuestion({
    required this.questionId,
    required this.number,
    required this.title,
    required this.correctShare,
    this.comments = 0,
  });

  final String questionId;
  final int number;

  /// A short name for the question.
  final String title;

  /// 0..1.
  final double correctShare;
  final int comments;

  HardQuestion copyWith({
    String? questionId,
    int? number,
    String? title,
    double? correctShare,
    int? comments,
  }) => HardQuestion(
    questionId: questionId ?? this.questionId,
    number: number ?? this.number,
    title: title ?? this.title,
    correctShare: correctShare ?? this.correctShare,
    comments: comments ?? this.comments,
  );
}

/// How a quiz the student made is doing (CF16 "Quiz insights").
final class CreatorStats {
  const CreatorStats({
    required this.quizId,
    required this.title,
    this.plays = 0,
    this.average = 0,
    this.finished = 0,
    this.helpfulComments = 0,
    this.hardest = const [],
    this.showRanking = false,
  });

  final String quizId;
  final String title;

  /// "128 Plays"; also "helped 128 students review".
  final int plays;

  /// 0..1, the mean score.
  final double average;

  /// 0..1, the share of plays that reached the end.
  final double finished;

  /// "42 people found your comments helpful".
  final int helpfulComments;

  /// Hardest first.
  final List<HardQuestion> hardest;
  final bool showRanking;

  CreatorStats copyWith({
    String? quizId,
    String? title,
    int? plays,
    double? average,
    double? finished,
    int? helpfulComments,
    List<HardQuestion>? hardest,
    bool? showRanking,
  }) => CreatorStats(
    quizId: quizId ?? this.quizId,
    title: title ?? this.title,
    plays: plays ?? this.plays,
    average: average ?? this.average,
    finished: finished ?? this.finished,
    helpfulComments: helpfulComments ?? this.helpfulComments,
    hardest: hardest ?? this.hardest,
    showRanking: showRanking ?? this.showRanking,
  );
}
