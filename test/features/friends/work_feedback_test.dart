import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/features/friends/presentation/screens/shared_link_screen.dart';
import 'package:classmeet/features/friends/presentation/widgets/delete_comment_sheet.dart';
import 'package:classmeet/features/friends/presentation/widgets/work_comment_tile.dart';
import 'package:classmeet/features/friends/presentation/widgets/work_comments_section.dart';
import 'package:classmeet/features/friends/presentation/widgets/work_like_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../study/classes_test_helpers.dart' show RouteStub;
import 'friends_test_helpers.dart';

Future<void> _open(
  WidgetTester tester,
  String code, {
  Size size = const Size(428, 926),
  double textScale = 1,
}) => pumpFriends(
  tester,
  open: Routes.sharedLink(code),
  size: size,
  textScale: textScale,
  extraRoutes: [
    GoRoute(
      path: '/study/flashcards/:deckId',
      builder: (_, state) =>
          RouteStub('flashcards ${state.pathParameters['deckId']}'),
    ),
  ],
);

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

WorkLikeButton _like(WidgetTester tester, Key key) =>
    tester.widget<WorkLikeButton>(find.byKey(key));

/// The [Semantics] widget that reads [label].
Finder _label(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label,
);

Finder _comment(String id) => find.byKey(ValueKey('comment-$id'));

/// The ids of the comments on the page, top to bottom.
List<String> _order(WidgetTester tester) {
  final tiles = tester.widgetList<WorkCommentTile>(
    find.byType(WorkCommentTile, skipOffstage: false),
  );
  return [for (final t in tiles) t.comment.id];
}

Future<void> _write(WidgetTester tester, String text) async {
  final field = find.descendant(
    of: find.byKey(WorkCommentsSection.fieldKey),
    matching: find.byType(EditableText),
  );
  await tester.scrollUntilVisible(
    field,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

void main() {
  group('likes on shared work (D-43)', () {
    testWidgets("a friend's work: Like counts, and comes off again", (
      tester,
    ) async {
      await _open(tester, 'R7DA');
      expect(_like(tester, SharedLinkScreen.likeKey).likes, 24);
      expect(_like(tester, SharedLinkScreen.likeKey).liked, isFalse);
      expect(_label('Like, 24 likes'), findsOneWidget);

      await tester.tap(find.byKey(SharedLinkScreen.likeKey));
      await tester.pumpAndSettle();
      expect(_like(tester, SharedLinkScreen.likeKey).likes, 25);
      expect(_like(tester, SharedLinkScreen.likeKey).liked, isTrue);

      await tester.tap(find.byKey(SharedLinkScreen.likeKey));
      await tester.pumpAndSettle();
      expect(_like(tester, SharedLinkScreen.likeKey).likes, 24);
    });

    testWidgets("the student's own work shows the count only", (tester) async {
      await _open(tester, 'R4DS');
      final like = _like(tester, SharedLinkScreen.likeKey);
      expect((like.likes, like.onPressed), (8, null));
      expect(_label('8 likes'), findsOneWidget);
    });
  });

  group('comments on shared work (D-43)', () {
    testWidgets('newest first, replies under, Creator, who may delete', (
      tester,
    ) async {
      await _open(tester, 'R7DA');
      await tester.scrollUntilVisible(
        find.text(WorkCommentsSection.titleOf(3)),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(_order(tester), ['wc-10', 'wc-8', 'wc-9']);
      expect(
        find.descendant(of: _comment('wc-10'), matching: find.text('You')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _comment('wc-9'),
          matching: find.text(WorkCommentTile.creatorLabel),
        ),
        findsOneWidget,
      );
      // Only the student's own comment can go on someone else's work.
      expect(find.byKey(WorkCommentTile.deleteKeyOf('wc-10')), findsOneWidget);
      expect(find.byKey(WorkCommentTile.deleteKeyOf('wc-8')), findsNothing);
      expect(find.byKey(WorkCommentTile.deleteKeyOf('wc-9')), findsNothing);
    });

    testWidgets('on their own work the student can delete every comment', (
      tester,
    ) async {
      await _open(tester, 'R4DS');
      await tester.scrollUntilVisible(
        find.byKey(WorkCommentTile.deleteKeyOf('wc-7')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(WorkCommentTile.deleteKeyOf('wc-6')), findsOneWidget);
      expect(find.byKey(WorkCommentTile.deleteKeyOf('wc-7')), findsOneWidget);
    });

    testWidgets('post a comment: it comes first and the field clears', (
      tester,
    ) async {
      await _open(tester, 'R7DA');
      await _write(tester, 'Thanks for this!');
      await _tapVisible(tester, find.byKey(WorkCommentsSection.postKey));
      expect(find.text(WorkCommentsSection.titleOf(4)), findsOneWidget);
      expect(_order(tester).first, startsWith('wc-new-'));
      expect(find.text('Thanks for this!'), findsOneWidget);
      final field = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(WorkCommentsSection.fieldKey),
          matching: find.byType(EditableText),
        ),
      );
      expect(field.controller.text, isEmpty);
    });

    testWidgets('an empty comment cannot be posted', (tester) async {
      await _open(tester, 'R7DA');
      await _write(tester, '   ');
      await tester.tap(find.byKey(WorkCommentsSection.postKey));
      await tester.pumpAndSettle();
      expect(find.text(WorkCommentsSection.titleOf(3)), findsOneWidget);
    });

    testWidgets('Reply answers in the thread; the reply can be dropped', (
      tester,
    ) async {
      await _open(tester, 'R7DA');
      await _tapVisible(tester, find.byKey(WorkCommentTile.replyKeyOf('wc-8')));
      expect(find.text('Replying to Kim Navarro'), findsOneWidget);
      expect(find.text(WorkCommentsSection.replyPlaceholder), findsOneWidget);

      await _tapVisible(tester, find.byKey(WorkCommentsSection.cancelReplyKey));
      expect(find.text('Replying to Kim Navarro'), findsNothing);

      await _tapVisible(tester, find.byKey(WorkCommentTile.replyKeyOf('wc-9')));
      // Answering a reply stays in its thread.
      expect(find.text('Replying to Ara Matias'), findsOneWidget);
      await _write(tester, 'Same here');
      await _tapVisible(tester, find.byKey(WorkCommentsSection.postKey));
      expect(find.textContaining('Replying to'), findsNothing);
      final order = _order(tester);
      expect(order.sublist(1, 3), ['wc-8', 'wc-9']);
      expect(order[3], startsWith('wc-new-'));
    });

    testWidgets('a comment can be liked', (tester) async {
      await _open(tester, 'R7DA');
      final key = WorkCommentsSection.likeKeyOf('wc-8');
      await _tapVisible(tester, find.byKey(key));
      expect(_like(tester, key).likes, 7);
      expect(_like(tester, key).liked, isTrue);
    });

    testWidgets('Delete asks first; Cancel keeps, Delete removes', (
      tester,
    ) async {
      await _open(tester, 'R4DS');
      await _tapVisible(
        tester,
        find.byKey(WorkCommentTile.deleteKeyOf('wc-6')),
      );
      expect(find.text(DeleteCommentSheet.title), findsOneWidget);
      expect(find.text(DeleteCommentSheet.body), findsOneWidget);
      await tester.tap(find.byKey(DeleteCommentSheet.cancelKey));
      await tester.pumpAndSettle();
      expect(_order(tester), contains('wc-6'));

      await _tapVisible(
        tester,
        find.byKey(WorkCommentTile.deleteKeyOf('wc-6')),
      );
      await tester.tap(find.byKey(DeleteCommentSheet.deleteKey));
      await tester.pumpAndSettle();
      expect(_order(tester), ['wc-7']);
      expect(find.text(WorkCommentsSection.titleOf(1)), findsOneWidget);
    });

    testWidgets('a comment with replies says they go too', (tester) async {
      await _open(tester, sampleCodeOfQuiz);
      await _tapVisible(
        tester,
        find.byKey(WorkCommentTile.deleteKeyOf('wc-1')),
      );
      expect(find.text(DeleteCommentSheet.bodyWithReplies), findsOneWidget);
      await tester.tap(find.byKey(DeleteCommentSheet.deleteKey));
      await tester.pumpAndSettle();
      expect(_order(tester), isNot(contains('wc-2')));
    });

    testWidgets("a name opens that person's profile, the student's PP1", (
      tester,
    ) async {
      await _open(tester, 'R7DA');
      await _tapVisible(
        tester,
        find.byKey(WorkCommentTile.authorKeyOf('wc-8')),
      );
      expect(stubOf('person kim-navarro'), findsOneWidget);

      await _open(tester, 'R7DA');
      await _tapVisible(
        tester,
        find.byKey(WorkCommentTile.authorKeyOf('wc-10')),
      );
      expect(stubOf('profile'), findsOneWidget);
    });

    testWidgets('no comments says so', (tester) async {
      await _open(tester, 'W3HW');
      await tester.scrollUntilVisible(
        find.text(WorkCommentsSection.emptyText),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(WorkCommentsSection.title), findsOneWidget);
    });

    testWidgets("a friend's deck: Study now and keep these flashcards", (
      tester,
    ) async {
      await _open(tester, 'F3OS');
      expect(
        find.text('Ara Dela Cruz shared flashcards: Operating System Terms'),
        findsOneWidget,
      );
      expect(find.text(SharedLinkScreen.getAppDeckLabel), findsOneWidget);
      await _tapVisible(tester, find.text(SharedLinkScreen.studyLabel));
      expect(stubOf('flashcards os-terms-flashcards'), findsOneWidget);
    });

    for (final (size, scale) in [
      (const Size(360, 640), 1.0),
      (const Size(360, 640), 1.3),
    ]) {
      testWidgets('fits at ${size.width.round()} with text x$scale', (
        tester,
      ) async {
        await _open(tester, sampleCodeOfQuiz, size: size, textScale: scale);
        await _tapVisible(
          tester,
          find.byKey(WorkCommentTile.replyKeyOf('wc-3')),
        );
        await tester.scrollUntilVisible(
          find.text(SharedLinkScreen.footer),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}

/// The student's quiz link (sharing samples).
const sampleCodeOfQuiz = '7HX2';
