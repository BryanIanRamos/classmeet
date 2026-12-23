import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_work_feedback_repository.dart';
import 'package:classmeet/data/models/work_feedback.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/friends/application/work_feedback_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Feedback whose writes fail while [failing] is set.
class _Flaky extends FakeWorkFeedbackRepository {
  _Flaky() : super(FakeConfig.instant);

  bool failing = true;

  @override
  Future<WorkReactions> setLiked(String code, {required bool liked}) => failing
      ? Future.error(const RepositoryException('down'))
      : super.setLiked(code, liked: liked);

  @override
  Future<WorkComment> postComment(
    String code,
    String body, {
    String? replyToId,
  }) => failing
      ? Future.error(const RepositoryException('down'))
      : super.postComment(code, body, replyToId: replyToId);
}

void main() {
  const code = 'R7DA';

  ProviderContainer make() {
    final container = ProviderContainer(
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    return container;
  }

  test('the reactions line', () {
    expect(
      reactionsLineOf(const WorkReactions(code: code, likes: 1, comments: 2)),
      '1 like · 2 comments',
    );
  });

  test('like, post, reply, like a comment and delete', () async {
    final c = make();
    final keep = c.listen(workFeedbackControllerProvider(code), (_, _) {});
    addTearDown(keep.close);
    c.listen(workReactionsProvider(code), (_, _) {});
    c.listen(workCommentsProvider(code), (_, _) {});
    final controller = c.read(workFeedbackControllerProvider(code).notifier);

    final before = await c.read(workReactionsProvider(code).future);
    await controller.toggleLike(before);
    final liked = await c.read(workReactionsProvider(code).future);
    expect((liked.likes, liked.likedByMe), (25, true));

    expect(await controller.post('   '), isFalse);
    expect(await controller.post('Nice one'), isTrue);
    var comments = await c.read(workCommentsProvider(code).future);
    final mine = comments.last;
    expect((mine.body, mine.isReply), ('Nice one', false));

    final kim = comments.firstWhere((x) => x.id == 'wc-8');
    controller.replyTo(kim);
    expect(c.read(workFeedbackControllerProvider(code)).replyingTo, kim);
    expect(await controller.post('Agreed'), isTrue);
    expect(c.read(workFeedbackControllerProvider(code)).replyingTo, isNull);
    comments = await c.read(workCommentsProvider(code).future);
    expect(comments.last.replyToId, 'wc-8');

    await controller.toggleCommentLike(kim);
    comments = await c.read(workCommentsProvider(code).future);
    expect(comments.firstWhere((x) => x.id == 'wc-8').likedByMe, isTrue);

    await controller.delete(mine);
    comments = await c.read(workCommentsProvider(code).future);
    expect(comments.where((x) => x.id == mine.id), isEmpty);
    expect((await c.read(workReactionsProvider(code).future)).comments, 4);
  });

  test('deleting the comment being answered closes the reply', () async {
    final c = make();
    final keep = c.listen(workFeedbackControllerProvider(code), (_, _) {});
    addTearDown(keep.close);
    final controller = c.read(workFeedbackControllerProvider(code).notifier);
    final mine = (await c.read(
      workCommentsProvider(code).future,
    )).firstWhere((x) => x.id == 'wc-10');
    controller.replyTo(mine);
    await controller.delete(mine);
    expect(c.read(workFeedbackControllerProvider(code)).replyingTo, isNull);
  });

  test('a failure says so, keeps the reply open, then clears', () async {
    final flaky = _Flaky();
    final c = ProviderContainer(
      overrides: [workFeedbackRepositoryProvider.overrideWithValue(flaky)],
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    final keep = c.listen(workFeedbackControllerProvider(code), (_, _) {});
    addTearDown(keep.close);
    final controller = c.read(workFeedbackControllerProvider(code).notifier);
    final kim = (await c.read(
      workCommentsProvider(code).future,
    )).firstWhere((x) => x.id == 'wc-8');

    controller.replyTo(kim);
    expect(await controller.post('Agreed'), isFalse);
    var state = c.read(workFeedbackControllerProvider(code));
    expect(state.failure, WorkFeedbackController.postFailed);
    expect(state.replyingTo, kim);
    expect(state.busy, isEmpty);

    await controller.toggleLike(
      await c.read(workReactionsProvider(code).future),
    );
    expect(
      c.read(workFeedbackControllerProvider(code)).failure,
      WorkFeedbackController.likeFailed,
    );

    controller.dismissFailure();
    flaky.failing = false;
    expect(await controller.post('Agreed'), isTrue);
    state = c.read(workFeedbackControllerProvider(code));
    expect((state.failure, state.replyingTo), (null, null));
  });
}
