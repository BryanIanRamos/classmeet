import '../models/comment.dart';
import '../repositories/comment_repository.dart';
import '../repositories/repository_exception.dart';
import 'fake_config.dart';
import 'fake_me.dart';
import 'samples/comment_samples.dart';

/// In-memory [CommentRepository]. New comments are posted as the signed-in
/// user and show up first.
class FakeCommentRepository implements CommentRepository {
  FakeCommentRepository(this._config, {DateTime Function()? clock, MeOf? me})
    : _clock = clock ?? DateTime.now,
      _meOf = me ?? sampleMe {
    _comments = sampleComments(_clock());
  }

  final FakeConfig _config;
  final DateTime Function() _clock;

  /// The signed-in student, read on each call (D-46): their name and
  /// program on their comments.
  final MeOf _meOf;
  late List<Comment> _comments;

  final Set<String> _markedHelpful = {};
  var _nextId = 14;

  /// [comment] with the student's current name and program when it is
  /// theirs.
  Comment _view(Comment comment) {
    if (comment.authorId != sampleMeId) return comment;
    final me = _meOf();
    return comment.copyWith(
      authorName: me.username,
      authorMeta: me.programLabel,
    );
  }

  @override
  Future<List<Comment>> fetchComments(
    String questionId, {
    CommentFilter filter = CommentFilter.all,
  }) => _config.answerList('fetchComments', () {
    final all = _comments.where((c) => c.questionId == questionId).map(_view);
    return switch (filter) {
      CommentFilter.all => all.toList(),
      CommentFilter.mostHelpful =>
        all.where((c) => c.tags.contains(CommentTag.mostHelpful)).toList()
          ..sort((a, b) => b.helpfulCount.compareTo(a.helpfulCount)),
      CommentFilter.fromCreator =>
        all.where((c) => c.tags.contains(CommentTag.creator)).toList(),
    };
  });

  @override
  Future<Comment> postComment(String questionId, String body) =>
      _config.answer('postComment', () {
        final text = body.trim();
        if (text.isEmpty) {
          throw const RepositoryException('A comment cannot be empty');
        }
        final comment = Comment(
          id: 'comment-${_nextId++}',
          questionId: questionId,
          authorId: sampleMeId,
          authorName: _meOf().username,
          authorMeta: _meOf().programLabel,
          postedAt: _clock(),
          body: text,
        );
        _comments = [comment, ..._comments];
        return comment;
      });

  /// The reports sent, for tests. Until the backend (D-18) nobody reads
  /// them.
  final List<({String commentId, ReportReason reason, String details})>
  reports = [];

  @override
  Future<Comment> fetchComment(String commentId) =>
      _config.answer('fetchComment', () {
        for (final c in _comments) {
          if (c.id == commentId) return _view(c);
        }
        throw RepositoryException('No comment "$commentId"');
      });

  @override
  Future<void> reportComment(
    String commentId, {
    required ReportReason reason,
    String details = '',
  }) => _config.answer('reportComment', () {
    if (!_comments.any((c) => c.id == commentId)) {
      throw RepositoryException('No comment "$commentId"');
    }
    reports.add((
      commentId: commentId,
      reason: reason,
      details: details.trim(),
    ));
  });

  /// Marks a comment helpful once per comment; asking again returns it
  /// unchanged.
  @override
  Future<Comment> markHelpful(String commentId) =>
      _config.answer('markHelpful', () {
        final index = _comments.indexWhere((c) => c.id == commentId);
        if (index < 0) {
          throw RepositoryException('Comment "$commentId" not found');
        }
        if (_markedHelpful.add(commentId)) {
          _comments[index] = _comments[index].copyWith(
            helpfulCount: _comments[index].helpfulCount + 1,
          );
        }
        return _view(_comments[index]);
      });
}
