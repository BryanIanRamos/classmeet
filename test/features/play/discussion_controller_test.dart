import 'dart:async';

import 'package:classmeet/data/models/comment.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/discussion_controller.dart';
import 'package:classmeet/features/play/application/play_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'question_test_helpers.dart';

/// The question every test opens the discussion of.
const _q = 'q';

/// Five comments: c1 and c4 are "Most helpful" (c4 has more marks, so it comes
/// first under that chip), c3 is the creator's.
List<Comment> _sample() => [
  commentOf(1, tags: {CommentTag.mostHelpful}),
  commentOf(2),
  commentOf(3, tags: {CommentTag.creator}),
  commentOf(4, tags: {CommentTag.mostHelpful}),
  commentOf(5),
];

/// The ids of [list], in order.
List<String> _ids(List<Comment> list) => [for (final c in list) c.id];

/// A container with [discussionControllerProvider] listened to (it is
/// auto-disposed), the way the sheet holds it.
class DiscussionHarness {
  DiscussionHarness._(this.container, this.comments, this.subscription);

  /// Opens the controller and lets the first load finish. To look at the sheet
  /// while it loads, hold the load with a gate of [comments].
  static Future<DiscussionHarness> open(QuestionComments comments) async {
    final container = ProviderContainer(
      overrides: [commentRepositoryProvider.overrideWithValue(comments)],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      discussionControllerProvider(_q),
      (_, _) {},
    );
    final harness = DiscussionHarness._(container, comments, subscription);
    await pumpEventQueue();
    return harness;
  }

  final ProviderContainer container;
  final QuestionComments comments;
  final ProviderSubscription<AsyncValue<DiscussionData>> subscription;

  DiscussionController get controller =>
      container.read(discussionControllerProvider(_q).notifier);

  AsyncValue<DiscussionData> get state => subscription.read();

  /// What the sheet shows; fails the test while it is loading.
  DiscussionData get data => state.requireValue;

  /// The controller is alive (it is auto-disposed once nothing listens).
  bool get exists => container.read(discussionControllerProvider(_q).exists);

  /// Stops listening, as closing the sheet does.
  void leave() => subscription.close();

  HelpfulMarks get marks => container.read(helpfulMarksProvider);

  /// Shows the preview under the question, which the sheet's posts and marks
  /// refresh, and returns what it lists.
  List<Comment> Function() watchPreview() {
    final preview = container.listen(questionCommentsProvider(_q), (_, _) {});
    addTearDown(preview.close);
    return () => preview.read().requireValue;
  }
}

void main() {
  group('DiscussionController: the first load', () {
    test('loads All, and counts the discussion', () async {
      final comments = QuestionComments(_sample());
      final h = await DiscussionHarness.open(comments);
      expect(h.state.hasValue, isTrue);
      expect(h.data.filter, CommentFilter.all);
      expect(_ids(h.data.comments), ['c1', 'c2', 'c3', 'c4', 'c5']);
      expect(h.data.listStatus, DiscussionListStatus.ready);
      expect(h.data.total, 5);
      expect(h.data.posting, isFalse);
      expect(h.data.postFailed, isFalse);
      expect(comments.filters, [CommentFilter.all]);
    });

    test('an empty discussion is ready with no comments', () async {
      final h = await DiscussionHarness.open(QuestionComments([]));
      expect(h.data.listStatus, DiscussionListStatus.ready);
      expect(h.data.comments, isEmpty);
      expect(h.data.total, 0);
    });

    test('stays loading until the list has answered, and ignores the chips '
        'and the composer until then', () async {
      final gate = Completer<void>();
      final comments = QuestionComments(_sample())..gate = gate;
      final h = await DiscussionHarness.open(comments);
      expect(h.state.isLoading, isTrue);
      expect(h.state.hasValue, isFalse);

      await h.controller.selectFilter(CommentFilter.mostHelpful);
      expect(await h.controller.post('Hello'), isFalse);
      await h.controller.markHelpful(commentOf(1));
      expect(comments.filters, [CommentFilter.all], reason: 'no other load');
      expect(comments.posted, isEmpty);
      expect(comments.marked, [
        'c1',
      ], reason: 'a mark does not need the list: only the list is patched');

      gate.complete();
      await pumpEventQueue();
      expect(h.data.filter, CommentFilter.all);
      expect(h.data.listStatus, DiscussionListStatus.ready);
      expect(h.data.comments, hasLength(5));
    });

    test(
      'a failed load is a failed list, with the chips still there',
      () async {
        final comments = QuestionComments(_sample())..fail = true;
        final h = await DiscussionHarness.open(comments);
        expect(
          h.state.hasValue,
          isTrue,
          reason: 'the sheet opens all the same',
        );
        expect(h.data.listStatus, DiscussionListStatus.failed);
        expect(h.data.comments, isEmpty);
        expect(h.data.total, isNull);

        comments.fail = false;
        await h.controller.retryList();
        expect(h.data.listStatus, DiscussionListStatus.ready);
        expect(h.data.total, 5);
        expect(comments.filters, [CommentFilter.all, CommentFilter.all]);
      },
    );

    test('another chip can be chosen after a failed load', () async {
      final comments = QuestionComments(_sample())..fail = true;
      final h = await DiscussionHarness.open(comments);
      comments.fail = false;
      await h.controller.selectFilter(CommentFilter.fromCreator);
      expect(h.data.filter, CommentFilter.fromCreator);
      expect(_ids(h.data.comments), ['c3']);
      expect(h.data.total, isNull, reason: 'All has not loaded');
    });
  });

  group('DiscussionController: the filter chips', () {
    test('a chip shows at once and loads its list under it', () async {
      final gate = Completer<void>();
      final comments = QuestionComments(_sample());
      final h = await DiscussionHarness.open(comments);
      comments.filterGates[CommentFilter.mostHelpful] = gate;

      unawaited(h.controller.selectFilter(CommentFilter.mostHelpful));
      expect(h.data.filter, CommentFilter.mostHelpful, reason: 'at once');
      expect(h.data.listStatus, DiscussionListStatus.loading);
      expect(h.data.total, 5, reason: 'the count is the discussion\'s');

      gate.complete();
      await pumpEventQueue();
      expect(h.data.listStatus, DiscussionListStatus.ready);
      expect(h.data.filter, CommentFilter.mostHelpful);
      expect(_ids(h.data.comments), ['c4', 'c1']);
      expect(h.data.total, 5);
      expect(comments.filters, [CommentFilter.all, CommentFilter.mostHelpful]);
    });

    test('From creator lists the creator\'s comments', () async {
      final h = await DiscussionHarness.open(QuestionComments(_sample()));
      await h.controller.selectFilter(CommentFilter.fromCreator);
      expect(_ids(h.data.comments), ['c3']);
      expect(h.data.total, 5);
    });

    test('All loads the whole list again', () async {
      final comments = QuestionComments(_sample());
      final h = await DiscussionHarness.open(comments);
      await h.controller.selectFilter(CommentFilter.fromCreator);
      await h.controller.selectFilter(CommentFilter.all);
      expect(h.data.filter, CommentFilter.all);
      expect(h.data.comments, hasLength(5));
      expect(comments.filters, [
        CommentFilter.all,
        CommentFilter.fromCreator,
        CommentFilter.all,
      ]);
    });

    test('a tap on the chosen chip does nothing', () async {
      final comments = QuestionComments(_sample());
      final h = await DiscussionHarness.open(comments);
      await h.controller.selectFilter(CommentFilter.all);
      expect(comments.filters, [CommentFilter.all], reason: 'chosen already');

      await h.controller.selectFilter(CommentFilter.mostHelpful);
      await h.controller.selectFilter(CommentFilter.mostHelpful);
      expect(comments.filters, [CommentFilter.all, CommentFilter.mostHelpful]);
    });

    test(
      'a tap on the chosen chip while it loads does not ask again',
      () async {
        final gate = Completer<void>();
        final comments = QuestionComments(_sample());
        final h = await DiscussionHarness.open(comments);
        comments.filterGates[CommentFilter.fromCreator] = gate;
        unawaited(h.controller.selectFilter(CommentFilter.fromCreator));
        await h.controller.selectFilter(CommentFilter.fromCreator);
        expect(comments.filters, hasLength(2));
        gate.complete();
        await pumpEventQueue();
        expect(h.data.listStatus, DiscussionListStatus.ready);
      },
    );

    test(
      'a failed list fails the list alone, and retryList loads it again',
      () async {
        final comments = QuestionComments(_sample());
        final h = await DiscussionHarness.open(comments);
        comments.fail = true;
        await h.controller.selectFilter(CommentFilter.mostHelpful);
        expect(h.data.listStatus, DiscussionListStatus.failed);
        expect(h.data.filter, CommentFilter.mostHelpful, reason: 'chip stays');
        expect(h.data.total, 5, reason: 'the count stays');
        expect(h.state.hasError, isFalse, reason: 'the sheet does not fail');

        comments.fail = false;
        unawaited(h.controller.retryList());
        expect(h.data.listStatus, DiscussionListStatus.loading);
        await pumpEventQueue();
        expect(h.data.listStatus, DiscussionListStatus.ready);
        expect(_ids(h.data.comments), ['c4', 'c1']);
      },
    );

    test('a tap on the chosen chip tries a failed list again', () async {
      final comments = QuestionComments(_sample());
      final h = await DiscussionHarness.open(comments);
      comments.fail = true;
      await h.controller.selectFilter(CommentFilter.fromCreator);
      comments.fail = false;
      await h.controller.selectFilter(CommentFilter.fromCreator);
      expect(h.data.listStatus, DiscussionListStatus.ready);
      expect(_ids(h.data.comments), ['c3']);
    });

    test('another chip can be chosen after a failed list', () async {
      final comments = QuestionComments(_sample());
      final h = await DiscussionHarness.open(comments);
      comments.fail = true;
      await h.controller.selectFilter(CommentFilter.mostHelpful);
      comments.fail = false;
      await h.controller.selectFilter(CommentFilter.all);
      expect(h.data.listStatus, DiscussionListStatus.ready);
      expect(h.data.comments, hasLength(5));
    });

    test('the answer of an older chip does not replace a newer one', () async {
      final gate = Completer<void>();
      final comments = QuestionComments(_sample());
      final h = await DiscussionHarness.open(comments);
      comments.filterGates[CommentFilter.mostHelpful] = gate;

      unawaited(h.controller.selectFilter(CommentFilter.mostHelpful));
      await h.controller.selectFilter(CommentFilter.fromCreator);
      expect(_ids(h.data.comments), ['c3']);

      // Most helpful answers last.
      gate.complete();
      await pumpEventQueue();
      expect(h.data.filter, CommentFilter.fromCreator);
      expect(_ids(h.data.comments), ['c3'], reason: 'the old answer');
      expect(h.data.listStatus, DiscussionListStatus.ready);
    });

    test('the failure of an older chip does not replace a newer one', () async {
      final gate = Completer<void>();
      final comments = QuestionComments(_sample());
      final h = await DiscussionHarness.open(comments);
      comments.filterGates[CommentFilter.mostHelpful] = gate;

      unawaited(h.controller.selectFilter(CommentFilter.mostHelpful));
      await h.controller.selectFilter(CommentFilter.fromCreator);
      gate.completeError(stubFailure);
      await pumpEventQueue();
      expect(h.data.listStatus, DiscussionListStatus.ready);
      expect(_ids(h.data.comments), ['c3']);
    });

    test('an answer after the sheet is gone is dropped', () async {
      final gate = Completer<void>();
      final comments = QuestionComments(_sample());
      final h = await DiscussionHarness.open(comments);
      comments.filterGates[CommentFilter.mostHelpful] = gate;

      unawaited(h.controller.selectFilter(CommentFilter.mostHelpful));
      h.leave();
      await pumpEventQueue();
      expect(h.exists, isFalse, reason: 'auto-disposed');

      gate.complete();
      await pumpEventQueue();
      expect(h.exists, isFalse, reason: 'the answer did not bring it back');
    });

    test('the sheet opens on All again after it was closed', () async {
      final comments = QuestionComments(_sample());
      final h = await DiscussionHarness.open(comments);
      await h.controller.selectFilter(CommentFilter.fromCreator);
      h.leave();
      await pumpEventQueue();
      final again = h.container.listen(
        discussionControllerProvider(_q),
        (_, _) {},
      );
      addTearDown(again.close);
      await pumpEventQueue();
      expect(again.read().requireValue.filter, CommentFilter.all);
      expect(again.read().requireValue.comments, hasLength(5));
    });
  });

  group('DiscussionController: posting', () {
    test('posts the trimmed text and shows the comment first', () async {
      final comments = QuestionComments(_sample());
      final h = await DiscussionHarness.open(comments);
      expect(await h.controller.post('  The CPU runs programs.  '), isTrue);
      expect(comments.posted, ['The CPU runs programs.']);
      expect(h.data.comments.first.body, 'The CPU runs programs.');
      expect(_ids(h.data.comments).skip(1), ['c1', 'c2', 'c3', 'c4', 'c5']);
      expect(h.data.total, 6);
      expect(h.data.posting, isFalse);
      expect(h.data.postFailed, isFalse);
      expect(h.data.listStatus, DiscussionListStatus.ready);
    });

    test('ignores an empty comment', () async {
      final comments = QuestionComments(_sample());
      final h = await DiscussionHarness.open(comments);
      expect(await h.controller.post(''), isFalse);
      expect(await h.controller.post('   \n '), isFalse);
      expect(comments.posted, isEmpty);
      expect(h.data.posting, isFalse);
      expect(h.data.comments, hasLength(5));
    });

    test('waits while it posts, and posts one comment at a time', () async {
      final gate = Completer<void>();
      final comments = QuestionComments(_sample())..postGate = gate;
      final h = await DiscussionHarness.open(comments);

      final first = h.controller.post('First');
      expect(h.data.posting, isTrue);
      expect(await h.controller.post('Second'), isFalse);
      expect(comments.posted, ['First']);

      gate.complete();
      expect(await first, isTrue);
      expect(h.data.posting, isFalse);
      expect(comments.posted, ['First']);
      expect(h.data.comments.first.body, 'First');
      expect(h.data.comments, hasLength(6));
    });

    test(
      'a failure says so, changes nothing else, and can be retried',
      () async {
        final comments = QuestionComments(_sample())..failPost = true;
        final h = await DiscussionHarness.open(comments);
        expect(await h.controller.post('Hello'), isFalse);
        expect(h.data.postFailed, isTrue);
        expect(h.data.posting, isFalse);
        expect(h.data.comments, hasLength(5), reason: 'nothing was added');
        expect(h.data.total, 5);

        comments.failPost = false;
        expect(await h.controller.post('Hello'), isTrue);
        expect(h.data.postFailed, isFalse);
        expect(h.data.comments.first.body, 'Hello');
        expect(comments.posted, ['Hello', 'Hello']);
      },
    );

    test('a new try clears the failure while it runs', () async {
      final gate = Completer<void>();
      final comments = QuestionComments(_sample())..failPost = true;
      final h = await DiscussionHarness.open(comments);
      await h.controller.post('Hello');
      expect(h.data.postFailed, isTrue);

      comments.postGate = gate;
      final retry = h.controller.post('Hello');
      expect(h.data.postFailed, isFalse);
      expect(h.data.posting, isTrue);
      gate.complete();
      expect(await retry, isFalse, reason: 'it fails again');
      expect(h.data.postFailed, isTrue);
    });

    test(
      'a comment posted under another chip shows All with it on top',
      () async {
        final comments = QuestionComments(_sample());
        final h = await DiscussionHarness.open(comments);
        await h.controller.selectFilter(CommentFilter.fromCreator);

        expect(await h.controller.post('Hello'), isTrue);
        await pumpEventQueue();
        expect(h.data.filter, CommentFilter.all, reason: 'a post is in All');
        expect(h.data.listStatus, DiscussionListStatus.ready);
        expect(h.data.comments.first.body, 'Hello');
        expect(h.data.comments, hasLength(6));
        expect(h.data.total, 6);
        expect(comments.filters.last, CommentFilter.all);
      },
    );

    test(
      'All shows at once with the new comment while it loads again',
      () async {
        final gate = Completer<void>();
        final comments = QuestionComments(_sample());
        final h = await DiscussionHarness.open(comments);
        await h.controller.selectFilter(CommentFilter.fromCreator);
        comments.filterGates[CommentFilter.all] = gate;

        expect(await h.controller.post('Hello'), isTrue);
        expect(h.data.filter, CommentFilter.all);
        expect(h.data.listStatus, DiscussionListStatus.loading);
        expect(h.data.total, 6);
        gate.complete();
        await pumpEventQueue();
        expect(h.data.listStatus, DiscussionListStatus.ready);
        expect(_ids(h.data.comments).first, 'posted-1');
      },
    );

    test(
      'keeps the new comment on top if the backend does not list it yet',
      () async {
        final comments = QuestionComments(_sample())..hidePosted = true;
        final h = await DiscussionHarness.open(comments);
        await h.controller.selectFilter(CommentFilter.fromCreator);

        expect(await h.controller.post('Hello'), isTrue);
        await pumpEventQueue();
        expect(h.data.filter, CommentFilter.all);
        expect(_ids(h.data.comments), [
          'posted-1',
          'c1',
          'c2',
          'c3',
          'c4',
          'c5',
        ]);
        expect(h.data.total, 6);
      },
    );

    test(
      'a list that was loading when the comment is posted is dropped',
      () async {
        final gate = Completer<void>();
        final comments = QuestionComments(_sample());
        final h = await DiscussionHarness.open(comments);
        comments.filterGates[CommentFilter.mostHelpful] = gate;
        unawaited(h.controller.selectFilter(CommentFilter.mostHelpful));

        expect(await h.controller.post('Hello'), isTrue);
        await pumpEventQueue();
        expect(h.data.filter, CommentFilter.all);
        gate.complete();
        await pumpEventQueue();
        expect(h.data.filter, CommentFilter.all, reason: 'the old answer');
        expect(h.data.comments.first.body, 'Hello');
      },
    );

    test('refreshes the preview under the question', () async {
      final comments = QuestionComments(_sample());
      final h = await DiscussionHarness.open(comments);
      final preview = h.watchPreview();
      await pumpEventQueue();
      expect(preview(), hasLength(5));
      final fetches = comments.fetches;

      await h.controller.post('Hello');
      await pumpEventQueue();
      expect(comments.fetches, fetches + 1);
      expect(preview(), hasLength(6));
      expect(preview().first.body, 'Hello');
    });

    test('a failed post leaves the preview alone', () async {
      final comments = QuestionComments(_sample())..failPost = true;
      final h = await DiscussionHarness.open(comments);
      h.watchPreview();
      await pumpEventQueue();
      final fetches = comments.fetches;
      await h.controller.post('Hello');
      await pumpEventQueue();
      expect(comments.fetches, fetches);
    });

    test(
      'still posts, and refreshes the preview, if the sheet is closed meanwhile',
      () async {
        final gate = Completer<void>();
        final comments = QuestionComments(_sample())..postGate = gate;
        final h = await DiscussionHarness.open(comments);
        final preview = h.watchPreview();
        await pumpEventQueue();

        final posting = h.controller.post('Hello');
        h.leave();
        await pumpEventQueue();
        expect(h.exists, isTrue, reason: 'kept alive while the post runs');

        gate.complete();
        expect(await posting, isTrue);
        await pumpEventQueue();
        expect(comments.posted, ['Hello']);
        expect(preview().first.body, 'Hello');
        expect(h.exists, isFalse, reason: 'gone once the post is in');
      },
    );

    test('a failed post after the sheet is closed does not throw', () async {
      final gate = Completer<void>();
      final comments = QuestionComments(_sample())..postGate = gate;
      final h = await DiscussionHarness.open(comments);
      comments.failPost = true;
      final posting = h.controller.post('Hello');
      h.leave();
      gate.complete();
      expect(await posting, isFalse);
      await pumpEventQueue();
      expect(h.exists, isFalse);
    });
  });

  group('DiscussionController: Helpful', () {
    test(
      'marks a comment, and the list shows the repository\'s count',
      () async {
        final comments = QuestionComments(_sample());
        final h = await DiscussionHarness.open(comments);
        await h.controller.markHelpful(commentOf(2));
        expect(comments.marked, ['c2']);
        final c2 = h.data.comments.firstWhere((c) => c.id == 'c2');
        expect(c2.helpfulCount, 3, reason: 'two marks, and this one');
        expect(h.marks.marked, {'c2'});
        expect(h.marks.pending, isEmpty);
        expect(h.marks.failed, isNull);
        expect(_ids(h.data.comments), ['c1', 'c2', 'c3', 'c4', 'c5']);
      },
    );

    test('marks a comment once', () async {
      final comments = QuestionComments(_sample());
      final h = await DiscussionHarness.open(comments);
      await h.controller.markHelpful(commentOf(2));
      await h.controller.markHelpful(commentOf(2));
      expect(comments.marked, ['c2']);
      expect(h.data.comments[1].helpfulCount, 3);
    });

    test(
      'looks on at once, and a second tap while it runs is ignored',
      () async {
        final gate = Completer<void>();
        final comments = QuestionComments(_sample())..helpfulGate = gate;
        final h = await DiscussionHarness.open(comments);
        final first = h.controller.markHelpful(commentOf(2));
        expect(h.marks.isOn('c2'), isTrue);
        expect(h.marks.pending, {'c2'});
        expect(h.data.comments[1].helpfulCount, 2, reason: 'not counted yet');
        unawaited(h.controller.markHelpful(commentOf(2)));
        expect(comments.marked, ['c2']);

        gate.complete();
        await first;
        expect(h.marks.isOn('c2'), isTrue);
        expect(h.marks.pending, isEmpty);
        expect(h.data.comments[1].helpfulCount, 3);
        expect(comments.marked, ['c2']);
      },
    );

    test('a failure leaves the count and the look as they were', () async {
      final comments = QuestionComments(_sample())..failHelpful = true;
      final h = await DiscussionHarness.open(comments);
      await h.controller.markHelpful(commentOf(2));
      expect(h.data.comments[1].helpfulCount, 2);
      expect(h.marks.isOn('c2'), isFalse);
      expect(h.marks.marked, isEmpty);
      expect(h.marks.pending, isEmpty);
      expect(h.marks.failed?.id, 'c2');
      expect(h.marks.failedIn(_q)?.id, 'c2');
      expect(h.marks.failedIn('other'), isNull, reason: 'another question');

      comments.failHelpful = false;
      await h.controller.markHelpful(h.marks.failed!);
      expect(h.marks.failed, isNull);
      expect(h.marks.isOn('c2'), isTrue);
      expect(h.data.comments[1].helpfulCount, 3);
      expect(comments.marked, ['c2', 'c2']);
    });

    test('a new mark clears the notice of the one that failed', () async {
      final comments = QuestionComments(_sample())..failHelpful = true;
      final h = await DiscussionHarness.open(comments);
      await h.controller.markHelpful(commentOf(2));
      expect(h.marks.failed, isNotNull);
      comments.failHelpful = false;
      await h.controller.markHelpful(commentOf(3));
      expect(h.marks.failed, isNull);
    });

    test('the notice of a failed mark can be dismissed', () async {
      final comments = QuestionComments(_sample())..failHelpful = true;
      final h = await DiscussionHarness.open(comments);
      await h.controller.markHelpful(commentOf(2));
      h.container.read(helpfulMarksProvider.notifier).dismissFailure();
      expect(h.marks.failed, isNull);
      expect(h.marks.failedIn(_q), isNull);
    });

    test('refreshes the preview under the question', () async {
      final comments = QuestionComments(_sample());
      final h = await DiscussionHarness.open(comments);
      final preview = h.watchPreview();
      await pumpEventQueue();
      expect(preview()[1].helpfulCount, 2);

      await h.controller.markHelpful(commentOf(2));
      await pumpEventQueue();
      expect(preview()[1].helpfulCount, 3);
    });

    test('a failed mark leaves the preview alone', () async {
      final comments = QuestionComments(_sample())..failHelpful = true;
      final h = await DiscussionHarness.open(comments);
      h.watchPreview();
      await pumpEventQueue();
      final fetches = comments.fetches;
      await h.controller.markHelpful(commentOf(2));
      await pumpEventQueue();
      expect(comments.fetches, fetches);
    });

    test('marks from the preview, with no sheet open', () async {
      final comments = QuestionComments(_sample());
      final container = ProviderContainer(
        overrides: [commentRepositoryProvider.overrideWithValue(comments)],
        retry: (_, _) => null,
      );
      addTearDown(container.dispose);
      final preview = container.listen(questionCommentsProvider(_q), (_, _) {});
      addTearDown(preview.close);
      await pumpEventQueue();

      final marks = container.read(helpfulMarksProvider.notifier);
      final updated = await marks.mark(commentOf(2), questionId: _q);
      expect(updated?.helpfulCount, 3);
      await pumpEventQueue();
      expect(container.read(helpfulMarksProvider).isOn('c2'), isTrue);
      expect(preview.read().requireValue[1].helpfulCount, 3);
      expect(
        await marks.mark(commentOf(2), questionId: _q),
        isNull,
        reason: 'once',
      );
      expect(comments.marked, ['c2']);
    });

    test(
      'a mark that answers after the sheet is gone changes nothing here',
      () async {
        final gate = Completer<void>();
        final comments = QuestionComments(_sample())..helpfulGate = gate;
        final h = await DiscussionHarness.open(comments);
        final marking = h.controller.markHelpful(commentOf(2));
        h.leave();
        await pumpEventQueue();
        gate.complete();
        await marking;
        await pumpEventQueue();
        expect(comments.marked, ['c2']);
        expect(h.exists, isFalse);
        expect(h.marks.isOn('c2'), isTrue, reason: 'the mark itself was kept');
      },
    );
  });
}
