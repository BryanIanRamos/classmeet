import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/models/comment.dart';
import 'package:classmeet/features/play/application/discussion_controller.dart';
import 'package:classmeet/features/play/presentation/widgets/discussion_list.dart';
import 'package:classmeet/features/play/presentation/widgets/question_comment_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../question_test_helpers.dart';

final _now = DateTime(2026, 11, 24, 19, 30);

/// What the list called, in order.
typedef _Calls = List<String>;

Future<_Calls> _pump(
  WidgetTester tester, {
  DiscussionListStatus status = DiscussionListStatus.ready,
  CommentFilter filter = CommentFilter.all,
  List<Comment> comments = const [],
  Set<String> on = const {},
  double width = 372,
  double textScale = 1,
}) async {
  final calls = <String>[];
  await pumpQuestionWidget(
    tester,
    DiscussionList(
      status: status,
      filter: filter,
      comments: comments,
      now: _now,
      isHelpfulOn: on.contains,
      onHelpful: (c) => calls.add('helpful ${c.id}'),
      onReply: () => calls.add('reply'),
      onReport: (c) => calls.add('report ${c.id}'),
      onRetry: () => calls.add('retry'),
    ),
    width: width,
    textScale: textScale,
    scrollable: true,
  );
  return calls;
}

void main() {
  setUpAll(loadAppFonts);

  group('DiscussionList (frame 128)', () {
    testWidgets('lists a tile for each comment, 12 apart, in order', (
      tester,
    ) async {
      await _pump(tester, comments: [commentOf(1), commentOf(2), commentOf(3)]);
      final tiles = [
        for (var i = 1; i <= 3; i++)
          tester.getRect(find.byKey(ValueKey('discussion-comment-c$i'))),
      ];
      expect(tiles[0].top, 0);
      expect(tiles[1].top - tiles[0].bottom, 12);
      expect(tiles[2].top - tiles[1].bottom, 12);
      expect(tiles[0].width, 372);
      expect(find.byType(QuestionCommentTile), findsNWidgets(3));
      expect(find.byType(AppLoader), findsNothing);
    });

    testWidgets('a tile shows the whole text', (tester) async {
      final body = 'word ' * 200;
      await _pump(tester, comments: [commentOf(1).copyWith(body: body)]);
      final tile = tester.widget<QuestionCommentTile>(
        find.byType(QuestionCommentTile),
      );
      expect(tile.maxBodyLines, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the tiles that look on are the ones given', (tester) async {
      await _pump(tester, comments: [commentOf(1), commentOf(2)], on: {'c2'});
      bool marked(String id) => tester
          .widget<QuestionCommentTile>(
            find.byKey(ValueKey('discussion-comment-$id')),
          )
          .helpfulMarked;
      expect(marked('c1'), isFalse);
      expect(marked('c2'), isTrue);
    });

    testWidgets('Helpful, Reply and Report call back, with the comment', (
      tester,
    ) async {
      final calls = await _pump(tester, comments: [commentOf(1), commentOf(2)]);
      await tester.tap(find.text('Helpful · 2'));
      await tester.tap(find.text('Reply').last);
      await tester.tap(find.text('Report').first);
      expect(calls, ['helpful c2', 'reply', 'report c1']);
    });

    testWidgets('a loader while the list loads, and no tiles', (tester) async {
      await _pump(
        tester,
        status: DiscussionListStatus.loading,
        comments: [commentOf(1)],
      );
      expect(find.byType(AppLoader), findsOneWidget);
      expect(find.byType(QuestionCommentTile), findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
    });

    testWidgets('an error with Try again when the list failed', (tester) async {
      final calls = await _pump(
        tester,
        status: DiscussionListStatus.failed,
        comments: [commentOf(1)],
      );
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text(DiscussionList.failedTitle), findsOneWidget);
      expect(find.byType(QuestionCommentTile), findsNothing);
      await tester.tap(find.text('Try again'));
      expect(calls, ['retry']);
    });

    for (final filter in CommentFilter.values) {
      testWidgets('an empty list under ${filter.label} says so', (
        tester,
      ) async {
        await _pump(tester, filter: filter);
        final (title, message) = DiscussionList.emptyCopy(filter);
        expect(find.byType(EmptyState), findsOneWidget);
        expect(find.text(title), findsOneWidget);
        expect(find.text(message), findsOneWidget);
        expect(find.byType(QuestionCommentTile), findsNothing);
      });
    }

    testWidgets('the empty words differ by chip', (tester) async {
      final titles = {
        for (final f in CommentFilter.values) DiscussionList.emptyCopy(f).$1,
      };
      expect(titles, hasLength(3));
    });

    for (final (width, scale) in const [
      (304.0, 1.0),
      (304.0, questionLargeText),
    ]) {
      for (final status in DiscussionListStatus.values) {
        testWidgets('${status.name}: no overflow at $width, text x$scale', (
          tester,
        ) async {
          await _pump(
            tester,
            status: status,
            width: width,
            textScale: scale,
            comments: [
              commentOf(
                1,
                tags: {CommentTag.mostHelpful, CommentTag.creator},
              ).copyWith(
                authorName: 'A student with a very long name indeed',
                body: 'word ' * 60,
              ),
            ],
          );
          expect(tester.takeException(), isNull);
          await tester.pump(const Duration(milliseconds: 100));
        });
      }
    }
  });
}
