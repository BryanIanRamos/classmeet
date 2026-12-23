import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/clock.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/display/app_avatar.dart';
import 'package:classmeet/data/models/comment.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/presentation/widgets/question_comment_tile.dart';
import 'package:classmeet/features/play/presentation/widgets/question_discussion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../question_test_helpers.dart';

/// The design's "now": the evening of Tuesday 24 November 2026.
final _now = DateTime(2026, 11, 24, 19, 30);

/// Bryan Ramos's comment of frame 126: the "Most helpful" one.
final _bryan = Comment(
  id: 'c1',
  questionId: 'q',
  authorId: 'me',
  authorName: 'Bryan Ramos',
  authorMeta: 'BSIT - II',
  postedAt: _now.subtract(const Duration(days: 3)),
  body:
      'Think of the CPU as the part that follows instructions, while the '
      'keyboard sends input.',
  helpfulCount: 42,
  tags: const {CommentTag.mostHelpful},
);

/// Ara Matias's comment of frame 126, a plain one on a single line.
final _ara = Comment(
  id: 'c2',
  questionId: 'q',
  authorId: 'ara',
  authorName: 'Ara Matias',
  authorMeta: 'BSIT - III',
  postedAt: _now.subtract(const Duration(hours: 1)),
  body: 'I mixed it up with RAM too. RAM stores, CPU executes.',
  helpfulCount: 2,
);

Future<List<String>> _pumpTile(
  WidgetTester tester,
  Comment comment, {
  double width = 394,
  double textScale = 1,
  bool helpfulMarked = false,
  int? maxBodyLines = QuestionCommentTile.bodyLines,
}) async {
  final taps = <String>[];
  await pumpQuestionWidget(
    tester,
    QuestionCommentTile(
      comment: comment,
      now: _now,
      helpfulMarked: helpfulMarked,
      maxBodyLines: maxBodyLines,
      onHelpful: () => taps.add('helpful'),
      onReply: () => taps.add('reply'),
      onReport: () => taps.add('report'),
    ),
    width: width,
    textScale: textScale,
  );
  return taps;
}

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

/// The pill around a button's label: the tile's own rounded box or, with no
/// fill, the label's gesture area.
Rect _pillOf(WidgetTester tester, String label) => _rect(
  tester,
  find
      .ancestor(of: find.text(label), matching: find.byType(GestureDetector))
      .first,
);

TextStyle _style(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style!;

void main() {
  setUpAll(loadAppFonts);

  group('commentAgeLabel (126, 128)', () {
    String age(Duration ago) => commentAgeLabel(_now.subtract(ago), _now);

    test('says how long ago, in the unit that fits', () {
      expect(age(Duration.zero), 'Just now');
      expect(age(const Duration(seconds: 59)), 'Just now');
      expect(age(const Duration(minutes: 1)), '1 min ago');
      expect(age(const Duration(minutes: 30)), '30 min ago');
      expect(age(const Duration(minutes: 59)), '59 min ago');
      expect(age(const Duration(hours: 1)), '1 hr ago');
      expect(age(const Duration(hours: 1, minutes: 59)), '1 hr ago');
      expect(age(const Duration(hours: 5)), '5 hrs ago');
      expect(age(const Duration(hours: 23, minutes: 59)), '23 hrs ago');
      expect(age(const Duration(days: 1)), '1 day ago');
      expect(age(const Duration(days: 3)), '3 days ago');
      expect(age(const Duration(days: 40)), '40 days ago');
    });

    test('a comment from the future is just now', () {
      expect(
        commentAgeLabel(_now.add(const Duration(hours: 2)), _now),
        'Just now',
      );
    });
  });

  group('QuestionCommentTile (frame 126, "Comment")', () {
    testWidgets('the first comment is 394 by 164, laid out like the design', (
      tester,
    ) async {
      await _pumpTile(tester, _bryan);
      final card = _rect(tester, find.byType(QuestionCommentTile));
      expect(card.size, const Size(394, 164));

      // The avatar: 32, 12 in; the header row is 60 tall, 12 inside the card.
      final avatar = _rect(tester, find.byType(AppAvatar));
      expect(avatar.size, const Size(32, 32));
      expect(avatar.left, 12);
      expect(avatar.top, 26);

      // The name and "BSIT - II · 3 days ago" 12 after the avatar.
      final name = _rect(tester, find.text('Bryan Ramos'));
      expect(name.left, 12 + 32 + 12);
      expect(name.top, 24);
      expect(name.height, 20);
      final meta = _rect(tester, find.text('BSIT - II'));
      expect(meta.height, 14);
      // C3 is centred in the 16 tall line it shares with the C1 dot.
      expect(meta.center.dy, name.bottom + 8);
      final dot = _rect(tester, find.text('·'));
      expect(dot.left - meta.right, 6);
      final when = _rect(tester, find.text('3 days ago'));
      expect(when.left - dot.right, 6);

      // The tag ends the row, 12 from the edge: 75 by 22.
      final tag = _rect(
        tester,
        find
            .ancestor(
              of: find.text('Most helpful'),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(tag.right, 394 - 12);
      expect(tag.width, closeTo(75, 1));
      expect(tag.height, 22);
      expect(tag.center.dy, closeTo(avatar.center.dy, 1));

      // The text: two lines of C1 under the 60 tall header.
      final body = _rect(tester, find.text(_bryan.body));
      expect(body.left, 12);
      expect(body.top, 12 + 60);
      expect(body.height, 32);

      // The buttons row: 48 tall (8 around 32), then the card's 12.
      final helpful = _pillOf(tester, 'Helpful · 42');
      expect(helpful.size.height, 32);
      expect(helpful.left, 12);
      expect(helpful.top, 12 + 60 + 32 + 8);
      expect(helpful.width, closeTo(95, 1));
      final reply = _pillOf(tester, 'Reply');
      expect(reply.left - helpful.right, 8);
      expect(reply.width, closeTo(68, 1));
      expect(reply.height, 32);
      final report = _pillOf(tester, 'Report');
      expect(report.right, 394 - 12);
      expect(report.width, closeTo(49, 1));
      expect(card.bottom - helpful.bottom, 8 + 12);
    });

    testWidgets('a one-line comment is 148 tall', (tester) async {
      await _pumpTile(tester, _ara);
      expect(tester.getSize(find.byType(QuestionCommentTile)).height, 148);
      expect(find.text('Most helpful'), findsNothing);
      expect(find.text('1 hr ago'), findsOneWidget);
    });

    testWidgets('colours and type follow the spec', (tester) async {
      await _pumpTile(tester, _bryan);
      final card = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(QuestionCommentTile),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = card.decoration as BoxDecoration;
      expect(decoration.color, AppColors.grey50);
      expect(decoration.borderRadius, BorderRadius.circular(12));

      expect(_style(tester, 'Bryan Ramos').color, AppColors.grey900);
      expect(_style(tester, 'Bryan Ramos').fontSize, AppTypography.b3.fontSize);
      expect(_style(tester, 'BSIT - II').color, AppColors.grey500);
      expect(_style(tester, 'BSIT - II').fontSize, AppTypography.c3.fontSize);
      expect(_style(tester, '·').fontSize, AppTypography.c1.fontSize);
      expect(_style(tester, '3 days ago').color, AppColors.grey500);
      expect(_style(tester, _bryan.body).color, AppColors.grey900);
      expect(_style(tester, _bryan.body).fontSize, AppTypography.c1.fontSize);

      // "Most helpful" is Sprout.
      expect(_style(tester, 'Most helpful').color, AppColors.sprout900);
      final tagDecoration =
          tester
                  .widget<Container>(
                    find
                        .ancestor(
                          of: find.text('Most helpful'),
                          matching: find.byType(Container),
                        )
                        .first,
                  )
                  .decoration!
              as BoxDecoration;
      expect(tagDecoration.color, AppColors.sprout100);
    });

    testWidgets('the Helpful pill of a most helpful comment is Talon', (
      tester,
    ) async {
      await _pumpTile(tester, _bryan);
      final pill = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.text('Helpful · 42'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = pill.decoration as BoxDecoration;
      expect(decoration.color, AppColors.talon100);
      expect(decoration.borderRadius, BorderRadius.circular(32));
      expect(_style(tester, 'Helpful · 42').color, AppColors.talon700);
      expect(_style(tester, 'Helpful · 42').fontWeight, FontWeight.w700);
      final icon = tester
          .widgetList<Icon>(find.byIcon(AppIcons.lightbulb))
          .single;
      expect(icon.color, AppColors.talon700);
      expect(icon.size, 16);
    });

    testWidgets('the Helpful pill of a comment the student marked is Talon', (
      tester,
    ) async {
      await _pumpTile(tester, _ara, helpfulMarked: true);
      final pill = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.text('Helpful · 2'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((pill.decoration as BoxDecoration).color, AppColors.talon100);
      expect(_style(tester, 'Helpful · 2').color, AppColors.talon700);
      expect(
        tester.widget<Icon>(find.byIcon(AppIcons.lightbulb)).color,
        AppColors.talon700,
      );
      // Reply stays grey.
      expect(_style(tester, 'Reply').color, AppColors.grey600);
    });

    testWidgets('the other buttons are grey: no fill, Grey-600, bold', (
      tester,
    ) async {
      await _pumpTile(tester, _ara);
      final pill = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.text('Helpful · 2'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((pill.decoration as BoxDecoration).color, isNull);
      expect(_style(tester, 'Helpful · 2').color, AppColors.grey600);
      expect(_style(tester, 'Helpful · 2').fontWeight, FontWeight.w700);
      expect(_style(tester, 'Reply').color, AppColors.grey600);
      expect(_style(tester, 'Reply').fontWeight, FontWeight.w700);
      expect(
        tester.widget<Icon>(find.byIcon(AppIcons.reply)).color,
        AppColors.grey600,
      );
      // Report is the plain weight.
      expect(_style(tester, 'Report').color, AppColors.grey600);
      expect(_style(tester, 'Report').fontWeight, AppTypography.c3.fontWeight);
    });

    testWidgets('a creator is tagged in Sky next to the other tag', (
      tester,
    ) async {
      await _pumpTile(
        tester,
        _bryan.copyWith(
          tags: const {CommentTag.mostHelpful, CommentTag.creator},
        ),
      );
      expect(find.text('Most helpful'), findsOneWidget);
      expect(find.text('Creator'), findsOneWidget);
      expect(_style(tester, 'Creator').color, AppColors.sky900);
      final creator =
          tester
                  .widget<Container>(
                    find
                        .ancestor(
                          of: find.text('Creator'),
                          matching: find.byType(Container),
                        )
                        .first,
                  )
                  .decoration!
              as BoxDecoration;
      expect(creator.color, AppColors.sky100);
      // Most helpful comes first, then Creator, at the end of the row.
      expect(
        _rect(tester, find.text('Most helpful')).right,
        lessThan(_rect(tester, find.text('Creator')).left),
      );
    });

    testWidgets('Helpful, Reply and Report call their own callbacks', (
      tester,
    ) async {
      final taps = await _pumpTile(tester, _bryan);
      await tester.tap(find.text('Helpful · 42'));
      await tester.tap(find.text('Reply'));
      await tester.tap(find.text('Report'));
      expect(taps, ['helpful', 'reply', 'report']);
    });

    testWidgets('Helpful tells screen readers whether it was marked', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      Tristate selected(String label) => tester
          .getSemantics(find.bySemanticsLabel(label))
          .getSemanticsData()
          .flagsCollection
          .isSelected;
      await _pumpTile(tester, _ara);
      expect(selected('Helpful · 2'), Tristate.isFalse);
      await _pumpTile(tester, _ara, helpfulMarked: true);
      expect(selected('Helpful · 2'), Tristate.isTrue);
      // Reply and Report are plain buttons.
      expect(selected('Reply'), Tristate.none);
      expect(selected('Report'), Tristate.none);
      handle.dispose();
    });

    testWidgets('each button is a labelled button for screen readers', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pumpTile(tester, _bryan);
      for (final label in ['Helpful · 42', 'Reply', 'Report']) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(label: label, isButton: true, hasTapAction: true),
        );
      }
      handle.dispose();
    });

    testWidgets('a long comment is cut after three lines', (tester) async {
      await _pumpTile(tester, _bryan.copyWith(body: 'word ' * 200));
      final text = tester.widget<Text>(find.textContaining('word word'));
      expect(text.maxLines, 3);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(_rect(tester, find.textContaining('word word')).height, 3 * 16);
    });

    testWidgets('with no line limit the whole comment shows', (tester) async {
      await _pumpTile(
        tester,
        _bryan.copyWith(body: 'word ' * 200),
        maxBodyLines: null,
      );
      final text = tester.widget<Text>(find.textContaining('word word'));
      expect(text.maxLines, isNull);
      expect(
        _rect(tester, find.textContaining('word word')).height,
        greaterThan(3 * 16),
      );
      expect(tester.takeException(), isNull);
    });

    for (final (width, scale) in const [
      (296.0, 1.0),
      (296.0, questionLargeText),
    ]) {
      testWidgets('no overflow at $width wide, text x$scale', (tester) async {
        await _pumpTile(
          tester,
          Comment(
            id: 'c',
            questionId: 'q',
            authorId: 'u',
            authorName: 'A student with a very long name indeed and then some',
            authorMeta: 'Bachelor of Science in Information Technology - II',
            postedAt: _now.subtract(const Duration(days: 40)),
            body: 'word ' * 60,
            helpfulCount: 123456,
            tags: const {CommentTag.mostHelpful, CommentTag.creator},
          ),
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('QuestionDiscussion (frame 126, "Frame 1287")', () {
    Future<QuestionComments> pumpDiscussion(
      WidgetTester tester,
      QuestionComments comments, {
      List<String>? taps,
      double width = 394,
    }) async {
      await pumpQuestionWidget(
        tester,
        QuestionDiscussion(
          questionId: 'q',
          onOpen: () => taps?.add('open'),
          onReply: () => taps?.add('reply'),
          onReport: (_) => taps?.add('report'),
        ),
        width: width,
        scrollable: true,
        overrides: [
          commentRepositoryProvider.overrideWithValue(comments),
          clockProvider.overrideWithValue(() => _now),
        ],
      );
      await tester.pumpAndSettle();
      return comments;
    }

    testWidgets('a 48 tall header, then the tiles 10 apart: 380 in all', (
      tester,
    ) async {
      await pumpDiscussion(tester, QuestionComments([_bryan, _ara]));
      expect(
        tester.getSize(find.byType(QuestionDiscussion)),
        const Size(394, 48 + 10 + 164 + 10 + 148),
      );
      final title = _rect(tester, find.text('Class discussion (2)'));
      expect(title.left, 0, reason: 'flush with the tiles');
      expect(title.top, 12);
      expect(title.height, 24);
      final link = _rect(tester, find.text('View all'));
      expect(link.right, 394);
      expect(link.height, 20);
      final tiles = [
        for (final c in [_bryan, _ara])
          _rect(tester, find.byKey(ValueKey('comment-${c.id}'))),
      ];
      expect(tiles[0].top, 48 + 10);
      expect(tiles[1].top - tiles[0].bottom, 10);
      expect(title.center.dy, 24);
    });

    testWidgets('the title is B2 and the link B3 in Sage', (tester) async {
      await pumpDiscussion(tester, QuestionComments([_bryan]));
      expect(_style(tester, 'Class discussion (1)').color, AppColors.grey900);
      expect(
        _style(tester, 'Class discussion (1)').fontSize,
        AppTypography.b2.fontSize,
      );
      expect(_style(tester, 'View all').color, AppColors.sage500);
      expect(_style(tester, 'View all').fontSize, AppTypography.b3.fontSize);
    });

    testWidgets('shows two tiles of many, counting them all', (tester) async {
      await pumpDiscussion(
        tester,
        QuestionComments([
          for (var i = 0; i < 13; i++) _ara.copyWith(id: 'c$i'),
        ]),
      );
      expect(find.text('Class discussion (13)'), findsOneWidget);
      expect(find.byType(QuestionCommentTile), findsNWidgets(2));
      expect(QuestionDiscussion.previewCount, 2);
    });

    testWidgets('View all opens, Reply replies, Report reports', (
      tester,
    ) async {
      final taps = <String>[];
      await pumpDiscussion(
        tester,
        QuestionComments([_bryan, _ara]),
        taps: taps,
      );
      await tester.tap(find.text('View all'));
      await tester.tap(find.text('Reply').first);
      await tester.tap(find.text('Report').first);
      expect(taps, ['open', 'reply', 'report']);
    });

    testWidgets('Helpful marks the comment here, and calls nothing', (
      tester,
    ) async {
      final taps = <String>[];
      final comments = QuestionComments([_bryan, _ara]);
      await pumpDiscussion(tester, comments, taps: taps);
      await tester.tap(find.text('Helpful · 2'));
      await tester.pumpAndSettle();
      expect(taps, isEmpty);
      expect(comments.marked, ['c2']);
    });

    testWidgets('a marked comment is Talon, and its count is the answer\'s', (
      tester,
    ) async {
      final gate = Completer<void>();
      final comments = QuestionComments([_bryan, _ara])..helpfulGate = gate;
      await pumpDiscussion(tester, comments);
      QuestionCommentTile tile(String id) => tester.widget<QuestionCommentTile>(
        find.byKey(ValueKey('comment-$id')),
      );
      expect(tile('c2').helpfulMarked, isFalse);
      await tester.tap(find.text('Helpful · 2'));
      await tester.pump();
      expect(tile('c2').helpfulMarked, isTrue, reason: 'at once');
      expect(find.text('Helpful · 2'), findsOneWidget, reason: 'not counted');

      gate.complete();
      await tester.pumpAndSettle();
      expect(tile('c2').helpfulMarked, isTrue);
      expect(find.text('Helpful · 3'), findsOneWidget);
      expect(tile('c1').helpfulMarked, isFalse);
      // The pill is Talon, as for a Most helpful comment.
      final pill = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.text('Helpful · 3'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((pill.decoration as BoxDecoration).color, AppColors.talon100);
    });

    testWidgets('a comment is marked once', (tester) async {
      final comments = QuestionComments([_bryan, _ara]);
      await pumpDiscussion(tester, comments);
      await tester.tap(find.text('Helpful · 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Helpful · 3'));
      await tester.pumpAndSettle();
      expect(comments.marked, ['c2']);
      expect(find.text('Helpful · 3'), findsOneWidget);
    });

    testWidgets('a failed mark leaves the count and says so; Helpful tries '
        'again', (tester) async {
      final comments = QuestionComments([_bryan, _ara])..failHelpful = true;
      await pumpDiscussion(tester, comments);
      await tester.tap(find.text('Helpful · 2'));
      await tester.pumpAndSettle();
      expect(find.text('Helpful · 2'), findsOneWidget);
      expect(find.text(QuestionDiscussion.markFailedNote), findsOneWidget);
      expect(
        tester
            .widget<QuestionCommentTile>(
              find.byKey(const ValueKey('comment-c2')),
            )
            .helpfulMarked,
        isFalse,
      );

      comments.failHelpful = false;
      await tester.tap(find.text('Helpful · 2'));
      await tester.pumpAndSettle();
      expect(find.text(QuestionDiscussion.markFailedNote), findsNothing);
      expect(find.text('Helpful · 3'), findsOneWidget);
    });

    testWidgets('the failure note belongs to its own question', (tester) async {
      final question = ValueNotifier('q');
      addTearDown(question.dispose);
      final comments = QuestionComments([_bryan, _ara])..failHelpful = true;
      await pumpQuestionWidget(
        tester,
        ValueListenableBuilder<String>(
          valueListenable: question,
          builder: (context, id, _) => QuestionDiscussion(
            questionId: id,
            onOpen: () {},
            onReply: () {},
            onReport: (_) {},
          ),
        ),
        scrollable: true,
        overrides: [
          commentRepositoryProvider.overrideWithValue(comments),
          clockProvider.overrideWithValue(() => _now),
        ],
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Helpful · 2'));
      await tester.pumpAndSettle();
      expect(find.text(QuestionDiscussion.markFailedNote), findsOneWidget);

      // The next question's discussion does not show it, and this one still does.
      question.value = 'other';
      await tester.pumpAndSettle();
      expect(find.text(QuestionDiscussion.markFailedNote), findsNothing);
      question.value = 'q';
      await tester.pumpAndSettle();
      expect(find.text(QuestionDiscussion.markFailedNote), findsOneWidget);
    });

    testWidgets('with no comments it says so and offers to add one', (
      tester,
    ) async {
      final taps = <String>[];
      await pumpDiscussion(tester, QuestionComments([]), taps: taps);
      expect(find.text('Class discussion (0)'), findsOneWidget);
      expect(
        find.text('No comments yet. Be the first to explain this one.'),
        findsOneWidget,
      );
      expect(find.text('View all'), findsNothing);
      expect(find.byType(QuestionCommentTile), findsNothing);
      await tester.tap(find.text('Add a comment'));
      expect(taps, ['open']);
    });

    testWidgets('a failed load says so, and Try again loads again', (
      tester,
    ) async {
      final comments = QuestionComments([_ara])..fail = true;
      await pumpDiscussion(tester, comments);
      expect(find.text('Class discussion'), findsOneWidget);
      expect(find.text("Couldn't load the class discussion."), findsOneWidget);
      final fetches = comments.fetches;
      comments.fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(comments.fetches, fetches + 1);
      expect(find.text('Class discussion (1)'), findsOneWidget);
    });

    testWidgets('shows nothing while the comments load', (tester) async {
      final comments = QuestionComments([_ara])..gate = Completer<void>();
      await pumpQuestionWidget(
        tester,
        QuestionDiscussion(
          questionId: 'q',
          onOpen: () {},
          onReply: () {},
          onReport: (_) {},
        ),
        scrollable: true,
        overrides: [
          commentRepositoryProvider.overrideWithValue(comments),
          clockProvider.overrideWithValue(() => _now),
        ],
      );
      await tester.pump();
      expect(tester.getSize(find.byType(QuestionDiscussion)).height, 0);
      comments.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Class discussion (1)'), findsOneWidget);
    });

    testWidgets('a header that does not fit does not overflow', (tester) async {
      await pumpDiscussion(tester, QuestionComments([_ara]), width: 160);
      expect(tester.takeException(), isNull);
    });
  });
}
