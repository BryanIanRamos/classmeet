/// Likes and comments on shared work (D-43): what a reviewer, quiz or deck
/// shared beyond Private gets from the students who open it. Anyone who
/// can open it can like it and comment; likes show as a count only.
library;

import 'people.dart';

/// A shared work's likes and comments, by its link [code].
final class WorkReactions {
  const WorkReactions({
    required this.code,
    this.likes = 0,
    this.comments = 0,
    this.likedByMe = false,
    this.isMine = false,
  });

  /// "R7DA": the end of its link.
  final String code;
  final int likes;

  /// Comments and replies together.
  final int comments;

  /// Whether the student likes it.
  final bool likedByMe;

  /// The student shared it: they see its likes but can't like it.
  final bool isMine;

  WorkReactions copyWith({
    String? code,
    int? likes,
    int? comments,
    bool? likedByMe,
    bool? isMine,
  }) => WorkReactions(
    code: code ?? this.code,
    likes: likes ?? this.likes,
    comments: comments ?? this.comments,
    likedByMe: likedByMe ?? this.likedByMe,
    isMine: isMine ?? this.isMine,
  );
}

/// A comment on shared work, or a reply to one (one level deep).
final class WorkComment {
  const WorkComment({
    required this.id,
    required this.code,
    required this.author,
    required this.postedAt,
    required this.body,
    this.replyToId,
    this.likes = 0,
    this.likedByMe = false,
    this.canDelete = false,
  });

  final String id;

  /// The link code of the work it is on.
  final String code;
  final PersonBrief author;
  final DateTime postedAt;
  final String body;

  /// The comment it answers; null for a comment on the work itself.
  final String? replyToId;
  final int likes;

  /// Whether the student likes it.
  final bool likedByMe;

  /// The student may delete it: they wrote it, or they own the work.
  final bool canDelete;

  bool get isReply => replyToId != null;

  WorkComment copyWith({
    String? id,
    String? code,
    PersonBrief? author,
    DateTime? postedAt,
    String? body,
    String? replyToId,
    int? likes,
    bool? likedByMe,
    bool? canDelete,
  }) => WorkComment(
    id: id ?? this.id,
    code: code ?? this.code,
    author: author ?? this.author,
    postedAt: postedAt ?? this.postedAt,
    body: body ?? this.body,
    replyToId: replyToId ?? this.replyToId,
    likes: likes ?? this.likes,
    likedByMe: likedByMe ?? this.likedByMe,
    canDelete: canDelete ?? this.canDelete,
  );
}

/// A comment with its replies.
typedef WorkThread = ({WorkComment comment, List<WorkComment> replies});

/// [comments] as threads: the newest comment first, each one's replies
/// oldest first under it. A reply whose comment is gone is left out.
List<WorkThread> workThreadsOf(Iterable<WorkComment> comments) {
  final tops = [
    for (final c in comments)
      if (!c.isReply) c,
  ]..sort((a, b) => b.postedAt.compareTo(a.postedAt));
  return [
    for (final top in tops)
      (
        comment: top,
        replies: [
          for (final c in comments)
            if (c.replyToId == top.id) c,
        ]..sort((a, b) => a.postedAt.compareTo(b.postedAt)),
      ),
  ];
}
