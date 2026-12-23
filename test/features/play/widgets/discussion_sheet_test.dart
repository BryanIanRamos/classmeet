import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/clock.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/inputs/app_text_field.dart';
import 'package:classmeet/core/widgets/layout/app_sheet.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/data/models/comment.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/discussion_controller.dart';
import 'package:classmeet/features/play/presentation/widgets/discussion_composer.dart';
import 'package:classmeet/features/play/presentation/widgets/discussion_list.dart';
import 'package:classmeet/features/play/presentation/widgets/discussion_sheet.dart';
import 'package:classmeet/features/play/presentation/widgets/question_comment_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../question_test_helpers.dart';

/// The design's "now": the evening of Tuesday 24 November 2026.
final _now = DateTime(2026, 11, 24, 19, 30);

/// A comment with [n] times ten marks, so its "Helpful · 20" is its own.
Comment _comment(int n, {Set<CommentTag> tags = const {}}) =>
    commentOf(n, tags: tags).copyWith(helpfulCount: n * 10);

/// Five comments: c1 and c4 are "Most helpful", c3 is the creator's.
List<Comment> _sample() => [
  _comment(1, tags: {CommentTag.mostHelpful}),
  _comment(2),
  _comment(3, tags: {CommentTag.creator}),
  _comment(4, tags: {CommentTag.mostHelpful}),
  _comment(5),
];

/// Opens the sheet over a page with an "Open" button, as the question screen
/// does, and lets it settle (not while a loader spins: pass `settle: false`).
/// [reports] gets the id of each comment reported.
Future<void> _open(
  WidgetTester tester,
  QuestionComments comments, {
  Size size = const Size(428, 926),
  double textScale = 1,
  bool focusComposer = false,
  List<String>? reports,
  bool settle = true,
}) async {
  useQuestionSize(tester, size);
  setQuestionTextScale(tester, textScale);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        commentRepositoryProvider.overrideWithValue(comments),
        clockProvider.overrideWithValue(() => _now),
      ],
      retry: (_, _) => null,
      child: MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => unawaited(
                  showDiscussionSheet(
                    context,
                    questionId: 'q',
                    focusComposer: focusComposer,
                    onReport: (comment) => reports?.add(comment.id),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// Puts the keyboard up: [height] dp of the screen are taken.
void _keyboard(WidgetTester tester, double height) {
  tester.view.viewInsets = FakeViewPadding(
    bottom: height * tester.view.devicePixelRatio,
  );
  addTearDown(tester.view.resetViewInsets);
}

Finder get _sheet => find.byType(DiscussionSheet);
Finder get _field => find.byType(AppTextField);
Finder get _send => find.byKey(DiscussionComposer.sendKey);

/// The tiles in the sheet, in order.
Finder get _tiles =>
    find.descendant(of: _sheet, matching: find.byType(QuestionCommentTile));

/// The chip labelled [label].
Finder _chip(String label) => find.widgetWithText(AppChip, label);

/// Whether the chip [label] is the chosen one.
bool _chosen(WidgetTester tester, String label) =>
    tester.widget<AppChip>(_chip(label)).selected;

/// The bodies of the tiles in the sheet, in order.
List<String> _bodies(WidgetTester tester) => [
  for (final tile in tester.widgetList<QuestionCommentTile>(_tiles))
    tile.comment.body,
];

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

/// The scroll view of the sheet's content.
ScrollableState _scroll(WidgetTester tester) => tester.state<ScrollableState>(
  find
      .descendant(of: find.byType(AppSheet), matching: find.byType(Scrollable))
      .first,
);

TextStyle _style(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style!;

/// Types [text] in the composer.
Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(_field, text);
  await tester.pump();
}

bool _sendOn(WidgetTester tester) =>
    tester.widget<TextButton>(_send).onPressed != null;

/// Whether the composer's field has the focus.
bool _focused(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;

void main() {
  setUpAll(loadAppFonts);

  group('DiscussionSheet (frame 128)', () {
    testWidgets('shows the title, the count, the chips, the comments and the '
        'composer', (tester) async {
      await _open(tester, QuestionComments(_sample()));
      expect(find.byType(AppSheet), findsOneWidget);
      expect(find.text('Class discussion'), findsOneWidget);
      expect(find.text('5 comments'), findsOneWidget);
      for (final label in ['All', 'Most helpful', 'From creator']) {
        expect(_chip(label), findsOneWidget);
      }
      expect(_chosen(tester, 'All'), isTrue);
      expect(_chosen(tester, 'Most helpful'), isFalse);
      expect(_chosen(tester, 'From creator'), isFalse);
      expect(_bodies(tester), [
        'Comment 1.',
        'Comment 2.',
        'Comment 3.',
        'Comment 4.',
        'Comment 5.',
      ]);
      expect(find.text('Share a helpful explanation...'), findsOneWidget);
      expect(
        find.text(
          'Be kind and explain why. Comments are visible to other students.',
        ),
        findsOneWidget,
      );
      expect(find.byIcon(AppIcons.sendHorizontal), findsOneWidget);
    });

    testWidgets('the title is S1 over the count in C3, a 42 tall block', (
      tester,
    ) async {
      await _open(tester, QuestionComments(_sample()));
      expect(_style(tester, 'Class discussion').fontSize, 18);
      expect(
        _style(tester, 'Class discussion').fontSize,
        AppTypography.s1.fontSize,
      );
      expect(_style(tester, 'Class discussion').color, AppColors.grey900);
      expect(_style(tester, '5 comments').fontSize, AppTypography.c3.fontSize);
      expect(_style(tester, '5 comments').color, AppColors.grey500);
      final title = _rect(tester, find.text('Class discussion'));
      final count = _rect(tester, find.text('5 comments'));
      expect(title.height, 28);
      expect(count.height, 14);
      expect(count.top, title.bottom);
      expect(count.left, title.left);
    });

    testWidgets('the content is laid out as in the design, 12 apart', (
      tester,
    ) async {
      await _open(tester, QuestionComments(_sample()));
      final sheet = _rect(tester, find.byType(AppSheet));
      final title = _rect(tester, find.text('Class discussion'));
      final chips = _rect(tester, find.byType(AppChip).first);
      final tiles = [
        for (final tile in _tiles.evaluate())
          tester.getRect(find.byWidget(tile.widget)),
      ];
      // 28 in from the sheet's sides (the screens' 12 + 16).
      expect(title.left, sheet.left + 28);
      expect(tiles.first.left, sheet.left + 28);
      expect(tiles.first.right, sheet.right - 28);
      // Title block (42), 12, chips (36), 12, tiles with 12 between.
      expect(chips.top, title.top + 42 + 12);
      expect(chips.height, 36);
      expect(tiles.first.top, chips.bottom + 12);
      expect(tiles[1].top - tiles[0].bottom, 12);
      // The grabber sits in the 24 row at the top, 12 under the panel's edge.
      expect(
        _rect(tester, find.byKey(const ValueKey('sheet-grabber'))).size,
        const Size(74, 3),
      );
      expect(title.top, sheet.top + 12 + 24 + 12);
    });

    testWidgets('is at most 928 of the design\'s 1076, on a tall list', (
      tester,
    ) async {
      await _open(
        tester,
        QuestionComments([for (var i = 1; i <= 20; i++) commentOf(i)]),
      );
      final sheet = _rect(tester, find.byType(AppSheet));
      expect(sheet.height, closeTo(926 * 928 / 1076, 0.01));
      expect(sheet.bottom, 926);
      expect(DiscussionSheet.heightFactor, closeTo(0.8625, 0.0001));
    });

    testWidgets('is as tall as its content when that is short', (tester) async {
      await _open(tester, QuestionComments([]));
      expect(
        _rect(tester, find.byType(AppSheet)).height,
        lessThan(926 * DiscussionSheet.heightFactor),
      );
    });

    testWidgets('the comments show whole, and scroll with the title', (
      tester,
    ) async {
      final long = commentOf(
        1,
      ).copyWith(body: List.generate(12, (i) => 'line$i').join(' ') * 6);
      await _open(
        tester,
        QuestionComments([long, for (var i = 2; i <= 12; i++) commentOf(i)]),
        size: const Size(360, 640),
      );
      final text = tester.widget<Text>(find.text(long.body));
      expect(text.maxLines, isNull, reason: 'not cut after three lines');
      expect(
        _rect(tester, find.text(long.body)).height,
        greaterThan(3 * 16),
        reason: 'it wraps on, and shows every line',
      );
      final scroll = _scroll(tester);
      expect(scroll.position.maxScrollExtent, greaterThan(0));
      final title = find.text('Class discussion');
      final top = tester.getTopLeft(title).dy;
      await tester.drag(_tiles.first, const Offset(0, -200));
      await tester.pump();
      expect(tester.getTopLeft(title).dy, lessThan(top));
      expect(find.byType(DiscussionComposer), findsOneWidget);
    });
  });

  group('the filter chips', () {
    testWidgets('Most helpful lists the comments marked most helpful', (
      tester,
    ) async {
      final comments = QuestionComments(_sample());
      await _open(tester, comments);
      await tester.tap(_chip('Most helpful'));
      await tester.pumpAndSettle();
      expect(_chosen(tester, 'Most helpful'), isTrue);
      expect(_chosen(tester, 'All'), isFalse);
      expect(_bodies(tester), ['Comment 4.', 'Comment 1.']);
      expect(comments.filters, [CommentFilter.all, CommentFilter.mostHelpful]);
    });

    testWidgets('From creator lists the creator\'s, and All goes back', (
      tester,
    ) async {
      await _open(tester, QuestionComments(_sample()));
      await tester.tap(_chip('From creator'));
      await tester.pumpAndSettle();
      expect(_chosen(tester, 'From creator'), isTrue);
      expect(_bodies(tester), ['Comment 3.']);
      await tester.tap(_chip('All'));
      await tester.pumpAndSettle();
      expect(_chosen(tester, 'All'), isTrue);
      expect(_tiles, findsNWidgets(5));
    });

    testWidgets('the count is the discussion\'s under every chip', (
      tester,
    ) async {
      await _open(tester, QuestionComments(_sample()));
      await tester.tap(_chip('From creator'));
      await tester.pumpAndSettle();
      expect(find.text('5 comments'), findsOneWidget);
      expect(_tiles, findsOneWidget);
    });

    testWidgets('a loader shows under the chips while a list loads', (
      tester,
    ) async {
      final comments = QuestionComments(_sample());
      await _open(tester, comments);
      final gate = Completer<void>();
      comments.filterGates[CommentFilter.mostHelpful] = gate;
      await tester.tap(_chip('Most helpful'));
      await tester.pump();
      expect(_chosen(tester, 'Most helpful'), isTrue, reason: 'at once');
      expect(find.byType(AppLoader), findsOneWidget);
      expect(_tiles, findsNothing);
      expect(find.text('Class discussion'), findsOneWidget);
      expect(find.text('5 comments'), findsOneWidget);
      expect(_chip('All'), findsOneWidget, reason: 'the chips stay');

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppLoader), findsNothing);
      expect(_tiles, findsNWidgets(2));
    });

    testWidgets('the first load shows a loader, and then the comments', (
      tester,
    ) async {
      final comments = QuestionComments(_sample())..gate = Completer<void>();
      await _open(tester, comments, settle: false);
      expect(find.byType(AppLoader), findsOneWidget);
      expect(find.text('Class discussion'), findsOneWidget);
      expect(_chip('All'), findsOneWidget);
      expect(find.text('5 comments'), findsNothing, reason: 'not known yet');
      expect(_tiles, findsNothing);
      comments.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('5 comments'), findsOneWidget);
      expect(_tiles, findsNWidgets(5));
    });

    testWidgets('the count line keeps its height until the count is known', (
      tester,
    ) async {
      final comments = QuestionComments(_sample())..gate = Completer<void>();
      await _open(tester, comments, settle: false);
      // The sheet grows upwards from the bottom, so measure from the title.
      double chipsUnderTitle() =>
          _rect(tester, find.byType(AppChip).first).top -
          _rect(tester, find.text('Class discussion')).top;
      final before = chipsUnderTitle();
      expect(before, 42 + 12);
      comments.gate!.complete();
      await tester.pumpAndSettle();
      expect(chipsUnderTitle(), before);
    });

    testWidgets('an empty discussion says so', (tester) async {
      await _open(tester, QuestionComments([]));
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No comments yet'), findsOneWidget);
      expect(find.text('Be the first to explain this one.'), findsOneWidget);
      expect(find.text('0 comments'), findsOneWidget);
      expect(_tiles, findsNothing);
    });

    testWidgets('an empty chip says so in its own words', (tester) async {
      await _open(tester, QuestionComments([commentOf(1), commentOf(2)]));
      await tester.tap(_chip('Most helpful'));
      await tester.pumpAndSettle();
      expect(find.text('No helpful comments yet'), findsOneWidget);
      await tester.tap(_chip('From creator'));
      await tester.pumpAndSettle();
      expect(find.text('Nothing from the creator yet'), findsOneWidget);
      expect(find.text('2 comments'), findsOneWidget);
      for (final filter in CommentFilter.values) {
        final (title, message) = DiscussionList.emptyCopy(filter);
        expect(title, isNotEmpty);
        expect(message, isNotEmpty);
      }
    });

    testWidgets('a failed load shows an error under the chips, and Try again '
        'loads it', (tester) async {
      final comments = QuestionComments(_sample())..fail = true;
      await _open(tester, comments);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text(DiscussionList.failedTitle), findsOneWidget);
      expect(_tiles, findsNothing);
      expect(_chip('All'), findsOneWidget);
      expect(_field, findsOneWidget, reason: 'the composer stays');

      comments.fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsNothing);
      expect(_tiles, findsNWidgets(5));
      expect(find.text('5 comments'), findsOneWidget);
    });

    testWidgets('a chip whose list fails keeps the chips, and Try again loads '
        'it', (tester) async {
      final comments = QuestionComments(_sample());
      await _open(tester, comments);
      comments.fail = true;
      await tester.tap(_chip('From creator'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsOneWidget);
      expect(_chosen(tester, 'From creator'), isTrue);
      expect(find.text('5 comments'), findsOneWidget);

      comments.fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(_bodies(tester), ['Comment 3.']);
    });

    testWidgets('another chip can be tapped while one is loading; the last '
        'one wins', (tester) async {
      final comments = QuestionComments(_sample());
      await _open(tester, comments);
      final gate = Completer<void>();
      comments.filterGates[CommentFilter.mostHelpful] = gate;
      await tester.tap(_chip('Most helpful'));
      await tester.pump();
      await tester.tap(_chip('From creator'));
      await tester.pumpAndSettle();
      expect(_bodies(tester), ['Comment 3.']);
      gate.complete();
      await tester.pumpAndSettle();
      expect(_bodies(tester), ['Comment 3.'], reason: 'the old answer');
      expect(_chosen(tester, 'From creator'), isTrue);
    });
  });

  group('the composer', () {
    testWidgets('is a 40 tall input and a 40 square send button', (
      tester,
    ) async {
      await _open(tester, QuestionComments(_sample()));
      final input = _rect(tester, find.byKey(AppTextField.boxKey));
      final send = _rect(tester, _send);
      expect(input.height, 40);
      expect(send.size, const Size(40, 40));
      expect(send.left - input.right, 12);
      expect(send.center.dy, input.center.dy);
      final footer = _rect(tester, find.byType(DiscussionComposer));
      expect(footer.left, 24, reason: 'the AppSheet footer inset');
      expect(footer.right, 428 - 24);
      expect(send.right, footer.right);
      final note = _rect(tester, find.text(DiscussionComposer.note));
      expect(note.top, input.bottom + 8);
      expect(_style(tester, DiscussionComposer.note).color, AppColors.grey400);
      expect(
        _style(tester, DiscussionComposer.note).fontSize,
        AppTypography.c3.fontSize,
      );
    });

    testWidgets('the send button has the design\'s radius 8, in Sage', (
      tester,
    ) async {
      await _open(tester, QuestionComments(_sample()));
      await _type(tester, 'Hello');
      final button = tester.widget<TextButton>(_send);
      final style = button.style!;
      final shape = style.shape!.resolve({}) as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(8));
      expect(style.backgroundColor!.resolve({}), AppColors.sage500);
      expect(style.iconSize!.resolve({}), 24);
      final icon = tester.widget<Icon>(find.byIcon(AppIcons.sendHorizontal));
      expect(icon.semanticLabel, DiscussionComposer.sendLabel);
    });

    testWidgets('a tap with nothing typed, or only spaces, posts nothing', (
      tester,
    ) async {
      final comments = QuestionComments(_sample());
      await _open(tester, comments);
      expect(_sendOn(tester), isTrue, reason: 'Sage, as the design draws it');
      await tester.tap(_send);
      await tester.pumpAndSettle();
      await _type(tester, '   ');
      await tester.tap(_send);
      await tester.pumpAndSettle();
      expect(comments.posted, isEmpty);
      expect(find.byType(AppLoader), findsNothing);
      expect(find.byType(AppAlert), findsNothing);
      expect(_tiles, findsNWidgets(5));
      // The spaces are still there: nothing was posted or cleared.
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        '   ',
      );
    });

    testWidgets('posting shows the comment first, empties the field', (
      tester,
    ) async {
      final comments = QuestionComments(_sample());
      await _open(tester, comments);
      await _type(tester, '  The CPU runs programs.  ');
      await tester.tap(_send);
      await tester.pumpAndSettle();
      expect(comments.posted, ['The CPU runs programs.']);
      expect(_bodies(tester).first, 'The CPU runs programs.');
      expect(_tiles, findsNWidgets(6));
      expect(find.text('6 comments'), findsOneWidget);
      expect(find.text('Just now'), findsOneWidget);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        isEmpty,
      );
      expect(_sendOn(tester), isTrue);
    });

    testWidgets('the keyboard\'s send key posts too', (tester) async {
      final comments = QuestionComments(_sample());
      await _open(tester, comments);
      await _type(tester, 'From the keyboard');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(comments.posted, ['From the keyboard']);
      expect(_bodies(tester).first, 'From the keyboard');
    });

    testWidgets('the send key on an empty field posts nothing', (tester) async {
      final comments = QuestionComments(_sample());
      await _open(tester, comments);
      await _type(tester, '  ');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(comments.posted, isEmpty);
    });

    testWidgets('a post goes back to the top of the list, where the comment '
        'is', (tester) async {
      await _open(
        tester,
        QuestionComments([for (var i = 1; i <= 12; i++) commentOf(i)]),
        size: const Size(360, 640),
      );
      await tester.drag(_tiles.first, const Offset(0, -800));
      await tester.pump();
      expect(_scroll(tester).position.pixels, greaterThan(0));
      await _type(tester, 'Hello');
      await tester.tap(_send);
      await tester.pumpAndSettle();
      expect(_scroll(tester).position.pixels, 0);
      expect(find.text('Hello'), findsOneWidget);
    });

    testWidgets('while it posts the send button waits, and shows a loader', (
      tester,
    ) async {
      final gate = Completer<void>();
      final comments = QuestionComments(_sample())..postGate = gate;
      await _open(tester, comments);
      await _type(tester, 'Hello');
      await tester.tap(_send);
      await tester.pump();
      expect(_sendOn(tester), isFalse);
      expect(find.byType(AppLoader), findsOneWidget);
      expect(find.byIcon(AppIcons.sendHorizontal), findsNothing);
      expect(
        tester.widget<AppLoader>(find.byType(AppLoader)).size,
        AppLoaderSize.tiny,
      );
      expect(
        tester.widget<AppLoader>(find.byType(AppLoader)).semanticLabel,
        DiscussionComposer.busyLabel,
      );
      // The text stays until the comment is in; a second tap, or the keyboard,
      // does not post again.
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'Hello',
      );
      await tester.tap(_send, warnIfMissed: false);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();
      expect(comments.posted, ['Hello']);

      gate.complete();
      await tester.pumpAndSettle();
      expect(comments.posted, ['Hello']);
      expect(find.byType(AppLoader), findsNothing);
      expect(find.byIcon(AppIcons.sendHorizontal), findsOneWidget);
      expect(_bodies(tester).first, 'Hello');
    });

    testWidgets('typing while it posts keeps what was typed', (tester) async {
      final gate = Completer<void>();
      final comments = QuestionComments(_sample())..postGate = gate;
      await _open(tester, comments);
      await _type(tester, 'Hello');
      await tester.tap(_send);
      await tester.pump();
      await _type(tester, 'Hello, and more');
      gate.complete();
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'Hello, and more',
      );
    });

    testWidgets('a failed post shows a notice, keeps the text, and Try again '
        'posts it', (tester) async {
      final comments = QuestionComments(_sample())..failPost = true;
      await _open(tester, comments);
      await _type(tester, 'Hello');
      await tester.tap(_send);
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsOneWidget);
      expect(find.text(DiscussionSheet.postFailedTitle), findsOneWidget);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'Hello',
      );
      expect(_sendOn(tester), isTrue, reason: 'the send button can try again');
      expect(_tiles, findsNWidgets(5));

      comments.failPost = false;
      await tester.tap(find.text(DiscussionSheet.retryLabel));
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsNothing);
      expect(comments.posted, ['Hello', 'Hello']);
      expect(_bodies(tester).first, 'Hello');
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        isEmpty,
      );
    });

    testWidgets('the send button tries a failed post again too', (
      tester,
    ) async {
      final comments = QuestionComments(_sample())..failPost = true;
      await _open(tester, comments);
      await _type(tester, 'Hello');
      await tester.tap(_send);
      await tester.pumpAndSettle();
      comments.failPost = false;
      await tester.tap(_send);
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsNothing);
      expect(_bodies(tester).first, 'Hello');
    });

    testWidgets('a comment posted under a chip shows All with it first', (
      tester,
    ) async {
      await _open(tester, QuestionComments(_sample()));
      await tester.tap(_chip('From creator'));
      await tester.pumpAndSettle();
      await _type(tester, 'Hello');
      await tester.tap(_send);
      await tester.pumpAndSettle();
      expect(_chosen(tester, 'All'), isTrue);
      expect(_bodies(tester).first, 'Hello');
      expect(_tiles, findsNWidgets(6));
    });
  });

  group('the comments', () {
    testWidgets('Helpful marks a comment: Talon, one more, once', (
      tester,
    ) async {
      final comments = QuestionComments(_sample());
      await _open(tester, comments);
      await tester.tap(find.text('Helpful · 20'));
      await tester.pumpAndSettle();
      expect(comments.marked, ['c2']);
      expect(find.text('Helpful · 21'), findsOneWidget);
      expect(find.text('Helpful · 20'), findsNothing);
      final tile = tester.widget<QuestionCommentTile>(
        find.byKey(const ValueKey('discussion-comment-c2')),
      );
      expect(tile.helpfulMarked, isTrue);
      // Marked once.
      await tester.tap(find.text('Helpful · 21'));
      await tester.pumpAndSettle();
      expect(comments.marked, ['c2']);
      expect(find.text('Helpful · 21'), findsOneWidget);
    });

    testWidgets('the pill looks on as soon as it is tapped, the count follows '
        'the answer', (tester) async {
      final gate = Completer<void>();
      final comments = QuestionComments(_sample())..helpfulGate = gate;
      await _open(tester, comments);
      await tester.tap(find.text('Helpful · 20'));
      await tester.pump();
      final tile = tester.widget<QuestionCommentTile>(
        find.byKey(const ValueKey('discussion-comment-c2')),
      );
      expect(tile.helpfulMarked, isTrue);
      expect(find.text('Helpful · 20'), findsOneWidget, reason: 'not yet');
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Helpful · 21'), findsOneWidget);
    });

    testWidgets('a failed mark leaves the count, and shows a notice that tries '
        'again', (tester) async {
      final comments = QuestionComments(_sample())..failHelpful = true;
      await _open(tester, comments);
      await tester.tap(find.text('Helpful · 20'));
      await tester.pumpAndSettle();
      expect(find.text('Helpful · 20'), findsOneWidget);
      expect(find.text(DiscussionSheet.markFailedTitle), findsOneWidget);
      expect(
        tester
            .widget<QuestionCommentTile>(
              find.byKey(const ValueKey('discussion-comment-c2')),
            )
            .helpfulMarked,
        isFalse,
      );

      comments.failHelpful = false;
      await tester.tap(find.text(DiscussionSheet.retryLabel));
      await tester.pumpAndSettle();
      expect(find.text(DiscussionSheet.markFailedTitle), findsNothing);
      expect(find.text('Helpful · 21'), findsOneWidget);
    });

    testWidgets('the notice of a failed mark can be closed', (tester) async {
      final comments = QuestionComments(_sample())..failHelpful = true;
      await _open(tester, comments);
      await tester.tap(find.text('Helpful · 20'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AppAlert),
          matching: find.byIcon(AppIcons.x),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsNothing);
    });

    testWidgets('Reply puts the cursor in the composer', (tester) async {
      await _open(tester, QuestionComments(_sample()));
      expect(_focused(tester), isFalse);
      await tester.tap(find.text('Reply').first);
      await tester.pump();
      expect(_focused(tester), isTrue);
    });

    testWidgets('opens with the composer focused for a reply', (tester) async {
      await _open(tester, QuestionComments(_sample()), focusComposer: true);
      expect(_focused(tester), isTrue);
    });

    testWidgets('opens with nothing focused otherwise', (tester) async {
      await _open(tester, QuestionComments(_sample()));
      expect(_focused(tester), isFalse);
    });

    testWidgets('Report calls back with the comment, and the sheet stays', (
      tester,
    ) async {
      final reports = <String>[];
      await _open(tester, QuestionComments(_sample()), reports: reports);
      await tester.tap(find.text('Report').at(2));
      await tester.pump();
      expect(reports, ['c3']);
      expect(_sheet, findsOneWidget);
    });
  });

  group('the keyboard', () {
    for (final size in questionSizes) {
      testWidgets('does not cover the composer at $size', (tester) async {
        await _open(
          tester,
          QuestionComments([for (var i = 1; i <= 12; i++) commentOf(i)]),
          size: size,
        );
        await tester.tap(_field);
        _keyboard(tester, 300);
        await tester.pumpAndSettle();
        final composer = _rect(tester, find.byType(DiscussionComposer));
        expect(composer.bottom, lessThanOrEqualTo(size.height - 300));
        final sheet = _rect(tester, find.byType(AppSheet));
        expect(sheet.bottom, size.height - 300);
        expect(sheet.top, greaterThanOrEqualTo(0));
        expect(
          _rect(tester, _send).bottom,
          lessThanOrEqualTo(size.height - 300),
        );
        // The title and the chips still show.
        expect(find.text('Class discussion'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a reply opens it with the keyboard and the composer in view', (
      tester,
    ) async {
      await _open(
        tester,
        QuestionComments([for (var i = 1; i <= 12; i++) commentOf(i)]),
        size: const Size(360, 640),
        focusComposer: true,
      );
      _keyboard(tester, 300);
      await tester.pumpAndSettle();
      expect(
        _rect(tester, find.byType(DiscussionComposer)).bottom,
        lessThanOrEqualTo(640 - 300),
      );
      expect(_focused(tester), isTrue);
    });

    testWidgets('closing the keyboard puts the sheet back', (tester) async {
      await _open(
        tester,
        QuestionComments([for (var i = 1; i <= 12; i++) commentOf(i)]),
      );
      final bottom = _rect(tester, find.byType(AppSheet)).bottom;
      _keyboard(tester, 300);
      await tester.pumpAndSettle();
      expect(_rect(tester, find.byType(AppSheet)).bottom, bottom - 300);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(_rect(tester, find.byType(AppSheet)).bottom, bottom);
    });

    testWidgets('the composer and a notice scroll, composer first, where the '
        'room runs out', (tester) async {
      final comments = QuestionComments(_sample())..failPost = true;
      await _open(
        tester,
        comments,
        size: const Size(360, 560),
        textScale: questionLargeText,
      );
      await _type(tester, 'Hello');
      _keyboard(tester, 300);
      await tester.tap(_send);
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsOneWidget);
      final footer = find.ancestor(
        of: find.byType(DiscussionComposer),
        matching: find.byType(SingleChildScrollView),
      );
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(of: footer.first, matching: find.byType(Scrollable))
            .first,
      );
      expect(scroll.position.maxScrollExtent, greaterThan(0));
      // Scrolled to the composer: it is whole, above the keyboard.
      expect(
        _rect(tester, find.byType(DiscussionComposer)).bottom,
        lessThanOrEqualTo(560 - 300),
      );
      expect(
        _rect(tester, find.byType(DiscussionComposer)).top,
        greaterThanOrEqualTo(_rect(tester, footer.first).top),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the composer does not scroll where there is room', (
      tester,
    ) async {
      await _open(tester, QuestionComments(_sample()));
      final footer = find.ancestor(
        of: find.byType(DiscussionComposer),
        matching: find.byType(SingleChildScrollView),
      );
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(of: footer.first, matching: find.byType(Scrollable))
            .first,
      );
      expect(scroll.position.maxScrollExtent, 0);
    });

    testWidgets('a failure notice and the keyboard on a small phone fit', (
      tester,
    ) async {
      final comments = QuestionComments(_sample())..failPost = true;
      await _open(
        tester,
        comments,
        size: const Size(360, 640),
        textScale: questionLargeText,
      );
      await _type(tester, 'Hello');
      _keyboard(tester, 300);
      await tester.tap(_send);
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsOneWidget);
      expect(
        _rect(tester, find.byType(DiscussionComposer)).bottom,
        lessThanOrEqualTo(640 - 300),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('closing the sheet', () {
    testWidgets('a drag down from the top closes it', (tester) async {
      await _open(tester, QuestionComments(_sample()));
      expect(_sheet, findsOneWidget);
      await tester.drag(
        find.byKey(const ValueKey('sheet-grabber')),
        const Offset(0, 700),
      );
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
    });

    testWidgets('a tap on the scrim closes it', (tester) async {
      await _open(tester, QuestionComments(_sample()));
      await tester.tapAt(const Offset(20, 40));
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
    });

    testWidgets('the back key closes it', (tester) async {
      await _open(tester, QuestionComments(_sample()));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });

    testWidgets('a drag on the list scrolls it, and does not close the sheet', (
      tester,
    ) async {
      await _open(
        tester,
        QuestionComments([for (var i = 1; i <= 12; i++) commentOf(i)]),
        size: const Size(360, 640),
      );
      await tester.drag(_tiles.first, const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(_sheet, findsOneWidget);
    });

    testWidgets('can be opened again after it was closed, on All', (
      tester,
    ) async {
      final comments = QuestionComments(_sample());
      await _open(tester, comments);
      await tester.tap(_chip('From creator'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(_chosen(tester, 'All'), isTrue);
      expect(_tiles, findsNWidgets(5));
    });

    testWidgets('closing while a comment posts still posts it', (tester) async {
      final gate = Completer<void>();
      final comments = QuestionComments(_sample())..postGate = gate;
      await _open(tester, comments);
      await _type(tester, 'Hello');
      await tester.tap(_send);
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      gate.complete();
      await tester.pumpAndSettle();
      expect(comments.posted, ['Hello']);
      expect(comments.comments.first.body, 'Hello');
      expect(tester.takeException(), isNull);
    });
  });

  group('layout', () {
    const longText =
        'A deliberately long sentence that has to wrap over several lines on '
        'a small screen at a large text size, like the longest real ones';

    Comment longComment(int n) => Comment(
      id: 'c$n',
      questionId: 'q',
      authorId: 'u$n',
      authorName: 'A student with a very long name indeed $n',
      authorMeta: 'Bachelor of Science in Information Technology - II',
      postedAt: DateTime(2026, 11, 20),
      body: '$longText. $longText. $longText.',
      helpfulCount: 1234,
      tags: const {CommentTag.mostHelpful, CommentTag.creator},
    );

    for (final size in questionSizes) {
      for (final scale in [1.0, questionLargeText]) {
        testWidgets('no overflow at $size, text x$scale, in every state', (
          tester,
        ) async {
          final comments = QuestionComments([
            for (var i = 1; i <= 6; i++) longComment(i),
          ]);
          await _open(tester, comments, size: size, textScale: scale);
          void noOverflow(String state) =>
              expect(tester.takeException(), isNull, reason: state);

          noOverflow('loaded');
          for (final label in ['Most helpful', 'From creator', 'All']) {
            await tester.ensureVisible(_chip(label));
            await tester.tap(_chip(label));
            await tester.pumpAndSettle();
            noOverflow('chip $label');
          }
          comments.fail = true;
          await tester.tap(_chip('Most helpful'));
          await tester.pumpAndSettle();
          noOverflow('failed list');
          comments.fail = false;
          await tester.tap(find.text('Try again'));
          await tester.pumpAndSettle();
          await tester.tap(_chip('All'));
          await tester.pumpAndSettle();

          await _type(tester, longText);
          comments.failPost = true;
          await tester.tap(_send);
          await tester.pumpAndSettle();
          noOverflow('failed post');
          comments.failPost = false;
          await tester.tap(find.text(DiscussionSheet.retryLabel));
          await tester.pumpAndSettle();
          noOverflow('posted');

          _keyboard(tester, 300);
          await tester.pumpAndSettle();
          noOverflow('keyboard');
          expect(
            _rect(tester, find.byType(DiscussionComposer)).bottom,
            lessThanOrEqualTo(size.height - 300),
          );
        });
      }

      testWidgets('an empty list does not overflow at $size, text x1.3', (
        tester,
      ) async {
        await _open(
          tester,
          QuestionComments([]),
          size: size,
          textScale: questionLargeText,
        );
        expect(tester.takeException(), isNull);
        await tester.tap(_chip('From creator'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('semantics', () {
    testWidgets('the title is a heading, and the chips say which is chosen', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester, QuestionComments(_sample()));
      final heading = tester
          .getSemantics(find.text('Class discussion'))
          .getSemanticsData();
      expect(heading.flagsCollection.isHeader, isTrue);
      final all = tester.getSemantics(_chip('All')).getSemanticsData();
      expect(all.flagsCollection.isSelected, Tristate.isTrue);
      final helpful = tester
          .getSemantics(_chip('Most helpful'))
          .getSemanticsData();
      expect(helpful.flagsCollection.isSelected, Tristate.isFalse);
      handle.dispose();
    });

    testWidgets('the send button is a labelled button', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, QuestionComments(_sample()));
      await _type(tester, 'Hello');
      expect(
        tester.getSemantics(_send),
        isSemantics(
          label: DiscussionComposer.sendLabel,
          isButton: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  });

  group('the controller of the sheet', () {
    testWidgets('lives as long as the sheet is open, and no longer', (
      tester,
    ) async {
      await _open(tester, QuestionComments(_sample()));
      final container = ProviderScope.containerOf(tester.element(_sheet));
      expect(container.read(discussionControllerProvider('q').exists), isTrue);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(container.read(discussionControllerProvider('q').exists), isFalse);
    });
  });
}
