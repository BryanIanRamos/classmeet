import '../models/people.dart';
import '../models/work_feedback.dart';
import '../repositories/repository_exception.dart';
import '../repositories/work_feedback_repository.dart';
import 'fake_config.dart';
import 'fake_me.dart';
import 'samples/people_samples.dart';
import 'samples/profile_samples.dart';
import 'samples/work_feedback_samples.dart';

/// In-memory [WorkFeedbackRepository] (D-43) over [sampleWorkLikes] and
/// [sampleWorkComments]. A code is known when someone else shared it
/// ([sampleSharedWorks]) or the student shares it beyond Private
/// ([myWorks], read on each call, so a share made later counts). The
/// student's likes, comments and deletes last as long as the fake. The
/// empty scenario has no likes and no comments; times come from [clock].
class FakeWorkFeedbackRepository implements WorkFeedbackRepository {
  FakeWorkFeedbackRepository(
    this._config, {
    List<SharedWork> Function()? myWorks,
    DateTime Function()? clock,
    MeOf? me,
  }) : _myWorks = myWorks ?? (() => const []),
       _meOf = me ?? sampleMe,
       _clock = clock ?? DateTime.now {
    if (!_config.isEmpty) _comments.addAll(sampleWorkComments(_clock()));
  }

  final FakeConfig _config;
  final List<SharedWork> Function() _myWorks;
  final DateTime Function() _clock;

  /// The signed-in student, read on each call (D-46).
  final MeOf _meOf;

  PersonBrief get _myBrief => briefOf(personOfProfile(_meOf()));

  final _comments = <WorkComment>[];

  /// Codes the student likes, and comment ids.
  final _liked = <String>{};
  final _likedComments = <String>{};
  var _nextId = 1;

  static String get _me => sampleUser.id;

  /// The owner of the work with [code]; throws for an unknown or private
  /// code.
  String _ownerOf(String code) {
    for (final work in sampleSharedWorks) {
      if (work.code == code) return work.ownerId;
    }
    for (final work in _myWorks()) {
      if (work.code == code) return _me;
    }
    throw RepositoryException('Unknown link: $code');
  }

  int _likesOf(String code) =>
      (_config.isEmpty ? 0 : sampleWorkLikes[code] ?? 0) +
      (_liked.contains(code) ? 1 : 0);

  WorkReactions _reactionsOf(String code) => WorkReactions(
    code: code,
    likes: _likesOf(code),
    comments: _comments.where((c) => c.code == code).length,
    likedByMe: _liked.contains(code),
    isMine: _ownerOf(code) == _me,
  );

  /// [comment] as the student sees it.
  WorkComment _view(WorkComment comment) {
    final liked = _likedComments.contains(comment.id);
    return comment.copyWith(
      author: comment.author.isMe ? _myBrief : null,
      likes: comment.likes + (liked ? 1 : 0),
      likedByMe: liked,
      canDelete: comment.author.isMe || _ownerOf(comment.code) == _me,
    );
  }

  WorkComment _commentOf(String id) {
    for (final comment in _comments) {
      if (comment.id == id) return comment;
    }
    throw RepositoryException('Unknown comment: $id');
  }

  @override
  Future<WorkReactions> fetchReactions(String code) =>
      _config.answer('fetchReactions', () => _reactionsOf(code));

  @override
  Future<WorkReactions> setLiked(String code, {required bool liked}) =>
      _config.answer('setLiked', () {
        if (_ownerOf(code) == _me) {
          throw const RepositoryException("Can't like your own work");
        }
        liked ? _liked.add(code) : _liked.remove(code);
        return _reactionsOf(code);
      });

  @override
  Future<List<WorkComment>> fetchComments(String code) =>
      // Not answerList: the empty scenario starts without comments, but
      // keeps the ones the student writes.
      _config.answer('fetchComments', () {
        _ownerOf(code);
        return [
          for (final comment in _comments)
            if (comment.code == code) _view(comment),
        ]..sort((a, b) => a.postedAt.compareTo(b.postedAt));
      });

  @override
  Future<WorkComment> postComment(
    String code,
    String body, {
    String? replyToId,
  }) => _config.answer('postComment', () {
    _ownerOf(code);
    final text = body.trim();
    if (text.isEmpty) throw const RepositoryException('Write a comment');
    String? parent;
    if (replyToId != null) {
      final to = _commentOf(replyToId);
      if (to.code != code) {
        throw RepositoryException('Comment $replyToId is not on $code');
      }
      parent = to.replyToId ?? to.id;
    }
    final comment = WorkComment(
      id: 'wc-new-${_nextId++}',
      code: code,
      author: _myBrief,
      postedAt: _clock(),
      body: text,
      replyToId: parent,
    );
    _comments.add(comment);
    return _view(comment);
  });

  @override
  Future<WorkComment> setCommentLiked(
    String commentId, {
    required bool liked,
  }) => _config.answer('setCommentLiked', () {
    final comment = _commentOf(commentId);
    liked ? _likedComments.add(commentId) : _likedComments.remove(commentId);
    return _view(comment);
  });

  @override
  Future<void> deleteComment(String commentId) =>
      _config.answer('deleteComment', () {
        final comment = _commentOf(commentId);
        if (!_view(comment).canDelete) {
          throw const RepositoryException("Can't delete this comment");
        }
        _comments.removeWhere(
          (c) => c.id == commentId || c.replyToId == commentId,
        );
      });
}
