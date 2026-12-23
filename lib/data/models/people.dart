/// People and following (D-35): someone's public profile, the people in a
/// follow list or credited on shared work, and the work they shared. Follow
/// is one-way and needs no answer; friends (CF8, two-way with requests) are
/// apart from it.
library;

import 'sharing.dart';

/// Someone in a follow list, or credited as the owner of shared work.
final class PersonBrief {
  const PersonBrief({
    required this.id,
    required this.name,
    required this.handle,
    this.caption = '',
    this.isMe = false,
  });

  final String id;

  /// "Ara Matias".
  final String name;

  /// "@ara.m".
  final String handle;

  /// "BSIT 3B · CSU".
  final String caption;

  /// Whether this is the signed-in student: their rows read "You" and never
  /// offer Follow.
  final bool isMe;

  PersonBrief copyWith({
    String? id,
    String? name,
    String? handle,
    String? caption,
    bool? isMe,
  }) => PersonBrief(
    id: id ?? this.id,
    name: name ?? this.name,
    handle: handle ?? this.handle,
    caption: caption ?? this.caption,
    isMe: isMe ?? this.isMe,
  );
}

/// A reviewer, quiz or deck someone shared beyond Private: a row on their
/// profile that opens the link's preview by [code].
final class SharedWork {
  const SharedWork({
    required this.ownerId,
    required this.kind,
    required this.itemId,
    required this.title,
    required this.code,
    this.classCode = '',
    this.itemCount = 0,
  });

  final String ownerId;
  final SharedKind kind;

  /// The reviewer, quiz or deck it opens.
  final String itemId;
  final String title;

  /// "R7DA": the end of its link.
  final String code;

  /// "CSC126"; empty when it belongs to no class.
  final String classCode;

  /// Pages of a reviewer, questions of a quiz, cards of a deck.
  final int itemCount;

  SharedWork copyWith({
    String? ownerId,
    SharedKind? kind,
    String? itemId,
    String? title,
    String? code,
    String? classCode,
    int? itemCount,
  }) => SharedWork(
    ownerId: ownerId ?? this.ownerId,
    kind: kind ?? this.kind,
    itemId: itemId ?? this.itemId,
    title: title ?? this.title,
    code: code ?? this.code,
    classCode: classCode ?? this.classCode,
    itemCount: itemCount ?? this.itemCount,
  );
}

/// Someone's profile as other students see it (D-35).
final class PublicProfile {
  const PublicProfile({
    required this.person,
    this.programLabel = '',
    this.schoolShort = '',
    this.followers = 0,
    this.following = 0,
    this.followsMe = false,
    this.bestStreakDays = 0,
    this.works = const [],
  });

  final PersonBrief person;

  /// "BSIT 3B".
  final String programLabel;

  /// "CSU".
  final String schoolShort;
  final int followers;
  final int following;

  /// Whether they follow the student ("Follows you").
  final bool followsMe;
  final int bestStreakDays;

  /// What they shared beyond Private, newest first.
  final List<SharedWork> works;

  PublicProfile copyWith({
    PersonBrief? person,
    String? programLabel,
    String? schoolShort,
    int? followers,
    int? following,
    bool? followsMe,
    int? bestStreakDays,
    List<SharedWork>? works,
  }) => PublicProfile(
    person: person ?? this.person,
    programLabel: programLabel ?? this.programLabel,
    schoolShort: schoolShort ?? this.schoolShort,
    followers: followers ?? this.followers,
    following: following ?? this.following,
    followsMe: followsMe ?? this.followsMe,
    bestStreakDays: bestStreakDays ?? this.bestStreakDays,
    works: works ?? this.works,
  );
}
