import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_sharing_repository.dart';
import 'package:classmeet/data/fakes/fake_work_feedback_repository.dart';
import 'package:classmeet/data/fakes/samples/people_samples.dart';
import 'package:classmeet/data/fakes/samples/sharing_samples.dart';
import 'package:classmeet/data/models/sharing.dart';
import 'package:classmeet/data/models/work_feedback.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:flutter_test/flutter_test.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

final _now = DateTime(2026, 12, 22, 10);

void main() {
  late FakeSharingRepository sharing;
  late FakeWorkFeedbackRepository repo;

  FakeWorkFeedbackRepository make(FakeConfig config) =>
      FakeWorkFeedbackRepository(
        config,
        myWorks: () => sharing.myWorks,
        clock: () => _now,
      );

  setUp(() {
    sharing = FakeSharingRepository(FakeConfig.instant, clock: () => _now);
    repo = make(FakeConfig.instant);
  });

  test("the student's shares beyond Private are their works", () {
    expect(sharing.myWorks.map((w) => (w.kind, w.code)), [
      (SharedKind.quiz, sampleShareCode),
      (SharedKind.reviewer, sampleReviewerShareCode),
    ]);
  });

  test("reactions: likes and comments; the student's work is theirs", () async {
    final mine = await repo.fetchReactions(sampleShareCode);
    expect(mine.likes, 12);
    expect(mine.comments, 5);
    expect(mine.isMine, isTrue);
    expect(mine.likedByMe, isFalse);

    final ara = await repo.fetchReactions('R7DA');
    expect((ara.likes, ara.comments, ara.isMine), (24, 3, false));

    final quiet = await repo.fetchReactions('W3HW');
    expect((quiet.likes, quiet.comments), (31, 0));
  });

  test('a like counts once and comes off again', () async {
    final liked = await repo.setLiked('R7DA', liked: true);
    expect((liked.likes, liked.likedByMe), (25, true));
    expect((await repo.setLiked('R7DA', liked: true)).likes, 25);
    final unliked = await repo.setLiked('R7DA', liked: false);
    expect((unliked.likes, unliked.likedByMe), (24, false));
  });

  test("the student can't like their own work", () {
    expect(
      repo.setLiked(sampleShareCode, liked: true),
      throwsA(isA<RepositoryException>()),
    );
  });

  test('a private or unknown code throws', () {
    expect(repo.fetchReactions('R9DS'), throwsA(isA<RepositoryException>()));
    expect(repo.fetchComments('NOPE'), throwsA(isA<RepositoryException>()));
  });

  test('sharing later makes the code known', () async {
    final settings = await sharing.fetchShareSettings(
      'data-structures-reviewer',
    );
    await sharing.saveShareSettings(
      settings.copyWith(access: ShareAccess.link),
    );
    final r = await repo.fetchReactions('R9DS');
    expect((r.likes, r.comments, r.isMine), (0, 0, true));
  });

  test('comments: oldest first, who may delete what', () async {
    final onMine = await repo.fetchComments(sampleShareCode);
    expect(onMine.map((c) => c.id), ['wc-5', 'wc-3', 'wc-4', 'wc-1', 'wc-2']);
    // Everything on the student's own work.
    expect(onMine.every((c) => c.canDelete), isTrue);

    final onAra = {
      for (final c in await repo.fetchComments('R7DA')) c.id: c.canDelete,
    };
    expect(onAra, {'wc-8': false, 'wc-9': false, 'wc-10': true});
  });

  test('threads: newest comment first, replies oldest first', () async {
    final threads = workThreadsOf(await repo.fetchComments(sampleShareCode));
    expect(threads.map((t) => t.comment.id), ['wc-1', 'wc-3', 'wc-5']);
    expect(threads.first.replies.map((c) => c.id), ['wc-2']);
    expect(threads[1].replies.single.author.name, 'Joshua Reyes');
  });

  test('posting a comment and a reply; a reply to a reply goes up', () async {
    final comment = await repo.postComment('R3VC', '  Thanks, Joshua!  ');
    expect(comment.body, 'Thanks, Joshua!');
    expect(comment.author.isMe, isTrue);
    expect(comment.postedAt, _now);
    expect(comment.canDelete, isTrue);
    expect(comment.isReply, isFalse);

    final reply = await repo.postComment(
      'R3VC',
      'Same question',
      replyToId: 'wc-12',
    );
    expect(reply.replyToId, 'wc-11');
    expect((await repo.fetchReactions('R3VC')).comments, 4);
  });

  test('an empty comment or a reply across works throws', () {
    expect(
      repo.postComment('R3VC', '   '),
      throwsA(isA<RepositoryException>()),
    );
    expect(
      repo.postComment('R3VC', 'Hi', replyToId: 'wc-8'),
      throwsA(isA<RepositoryException>()),
    );
  });

  test('liking a comment', () async {
    final liked = await repo.setCommentLiked('wc-8', liked: true);
    expect((liked.likes, liked.likedByMe), (7, true));
    final again = (await repo.fetchComments('R7DA')).first;
    expect((again.id, again.likes, again.likedByMe), ('wc-8', 7, true));
    expect((await repo.setCommentLiked('wc-8', liked: false)).likes, 6);
  });

  test(
    "deleting: the student's own, any on their work, never others'",
    () async {
      await repo.deleteComment('wc-10');
      expect((await repo.fetchComments('R7DA')).map((c) => c.id), [
        'wc-8',
        'wc-9',
      ]);
      expect(repo.deleteComment('wc-8'), throwsA(isA<RepositoryException>()));

      // A comment on the student's quiz goes with its reply.
      await repo.deleteComment('wc-3');
      final left = await repo.fetchComments(sampleShareCode);
      expect(left.map((c) => c.id), ['wc-5', 'wc-1', 'wc-2']);
      expect(repo.deleteComment('wc-3'), throwsA(isA<RepositoryException>()));
    },
  );

  test('a comment author is someone of the people world', () async {
    final comments = await repo.fetchComments('W1CB');
    expect(comments.single.author.id, 'bea-lim');
    expect(samplePersonOf(comments.single.author.id), isNotNull);
  });

  test(
    'empty: no likes or comments, but what the student writes stays',
    () async {
      final empty = make(_empty);
      final r = await empty.fetchReactions('R7DA');
      expect((r.likes, r.comments), (0, 0));
      expect(await empty.fetchComments('R7DA'), isEmpty);
      await empty.postComment('R7DA', 'First!');
      expect(await empty.fetchComments('R7DA'), hasLength(1));
      expect((await empty.setLiked('R7DA', liked: true)).likes, 1);
    },
  );

  test('error: every call throws', () {
    final broken = make(_error);
    expect(broken.fetchReactions('R7DA'), throwsA(isA<RepositoryException>()));
    expect(broken.fetchComments('R7DA'), throwsA(isA<RepositoryException>()));
  });
}
