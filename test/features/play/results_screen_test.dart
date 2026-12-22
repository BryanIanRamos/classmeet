import 'dart:async';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/app_progress_bar.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/data/fakes/samples/leaderboard_samples.dart';
import 'package:classmeet/data/models/leaderboard.dart';
import 'package:classmeet/features/play/presentation/screens/leaderboard_screen.dart';
import 'package:classmeet/features/play/presentation/screens/mistake_bank_screen.dart';
import 'package:classmeet/features/play/presentation/screens/play_hub_screen.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_results_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/ranking_privacy_sheet.dart';
import 'package:classmeet/features/play/presentation/widgets/results_comparison_card.dart';
import 'package:classmeet/features/play/presentation/widgets/results_headline.dart';
import 'package:classmeet/features/play/presentation/widgets/results_hero.dart';
import 'package:classmeet/features/play/presentation/widgets/results_leaderboard.dart';
import 'package:classmeet/features/play/presentation/widgets/results_leaderboard_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import 'results_test_helpers.dart';

final _rows = find.byType(ResultsLeaderboardRow);
final _back = find.bySemanticsLabel('Back');
final _sheet = find.byType(RankingPrivacySheet);
final _youRow = find.byKey(const ValueKey('results-row-4'));

Finder _button(String label) => find.widgetWithText(AppButton, label);

Finder _chip(LeaderboardScope scope) =>
    find.byKey(ResultsLeaderboard.scopeKey(scope));

Finder _option(RankingVisibility visibility) =>
    find.byKey(ValueKey('ranking-option-${visibility.name}'));

/// The scope of the one chip that is chosen.
LeaderboardScope? _chosen(WidgetTester tester) {
  final chosen = [
    for (final scope in LeaderboardScope.values)
      if (tester.widget<AppChip>(_chip(scope)).selected) scope,
  ];
  return chosen.length == 1 ? chosen.single : null;
}

/// The names of the rows built, top to bottom.
List<String> _names(WidgetTester tester) => [
  for (final row in tester.widgetList<ResultsLeaderboardRow>(_rows))
    row.entry.name,
];

Future<void> _tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Taps the chip of [scope] and looks at the page while its rows load.
Future<void> _chooseWhileLoading(
  WidgetTester tester,
  LeaderboardScope scope,
) async {
  await tester.ensureVisible(_chip(scope));
  await tester.tap(_chip(scope));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// Opens the sheet from the user's row and waits for it.
Future<void> _openSheet(WidgetTester tester) async {
  await _tapAndSettle(tester, _youRow);
  expect(_sheet, findsOneWidget);
}

/// The user's row, as the leaderboard would list it after the user chose to
/// show their username.
final _youAsBryan = designYou.copyWith(
  name: 'Bryan',
  visibility: RankingVisibility.displayName,
);

void main() {
  // Real type, so wraps and heights are the shipped ones.
  setUpAll(loadAppFonts);

  group('QuizResultsScreen (132): the design', () {
    testWidgets('opens at its route, over the page that opened it', (
      tester,
    ) async {
      await openResults(tester);
      expect(location(tester), Routes.quizResults('attempt-1'));
      expect(find.byType(QuizResultsScreen), findsOneWidget);
      expect(find.byType(ResultsHero), findsOneWidget);
    });

    testWidgets('says "Nice work!" with the points and XP of the attempt', (
      tester,
    ) async {
      await openResults(tester);
      expect(find.text('Nice work!'), findsOneWidget);
      expect(
        find.text("You're making progress. Keep it going!"),
        findsOneWidget,
      );
      expect(find.text('+8 study points'), findsOneWidget);
      expect(find.text('+40 XP'), findsOneWidget);
    });

    testWidgets('takes the points and the XP from the attempt shown', (
      tester,
    ) async {
      final attempts = StubAttempts(
        attempt: finishedAttempt(correct: 10, points: 3, xp: 15),
      );
      await openResults(tester, attempts: attempts);
      expect(find.text('+3 study points'), findsOneWidget);
      expect(find.text('+15 XP'), findsOneWidget);
      expect(find.text('+8 study points'), findsNothing);
    });

    testWidgets('compares this attempt with the one before', (tester) async {
      await openResults(tester);
      expect(find.text('Previous attempt'), findsOneWidget);
      expect(find.text('12/20 · 60%'), findsOneWidget);
      expect(find.text('This attempt'), findsOneWidget);
      expect(find.text('16/20 · 80%'), findsOneWidget);
      expect(
        find.text('+20 percentage points since last time'),
        findsOneWidget,
      );
      // The bar shows the true share of this attempt (INC-34).
      final bar = tester.widget<AppProgressBar>(find.byType(AppProgressBar));
      expect(bar.value, closeTo(0.8, 1e-9));
      expect(bar.flatFill, isTrue);
      expect(bar.segments, isNull);
    });

    testWidgets('shows the class leaderboard as the design draws it', (
      tester,
    ) async {
      await openResults(tester);
      expect(find.text('Class leaderboard'), findsOneWidget);
      expect(find.text('View all'), findsOneWidget);
      for (final label in ['Friend', 'Class', 'Link']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(_chosen(tester), LeaderboardScope.friend);
      expect(_names(tester), [
        'Joshua Rosales',
        'Big Mac',
        'Anonymous Hoot',
        'Owl_4821',
      ]);
      for (final text in [
        '4:12 · 100%',
        '5:03 · 95%',
        '5:58 · 90%',
        '6:59 · 80%',
        '20/20',
        '19/20',
        '18/20',
        '16/20',
        'Nickname',
        'Anonymous',
        'You',
        'First attempt counts for ranking',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
    });

    testWidgets('has "Review missed" and "Done" pinned under the page', (
      tester,
    ) async {
      await openResults(tester);
      final review = tester.widget<AppButton>(_button('Review missed'));
      final done = tester.widget<AppButton>(_button('Done'));
      expect(review.style, AppButtonStyle.outline);
      expect(done.style, AppButtonStyle.filled);
      expect(review.onPressed, isNotNull);
      expect(done.onPressed, isNotNull);
      // Pinned: 48 tall, 28 in from the edges, 28 above the bottom, and the
      // page scrolls above them.
      const near = 0.5;
      final reviewBox = tester.getRect(_button('Review missed'));
      final doneBox = tester.getRect(_button('Done'));
      expect(reviewBox.height, closeTo(48, near));
      expect(reviewBox.left, closeTo(28, near));
      expect(doneBox.right, closeTo(428 - 28, near));
      expect(doneBox.bottom, closeTo(926 - 28, near));
      expect(doneBox.left - reviewBox.right, closeTo(12, near));
    });

    testWidgets('lays the page out as the spec does, at 428', (tester) async {
      await openResults(tester);
      const near = 0.5;
      // The art, then the page with 16 round it and 12 between its parts.
      final hero = tester.getRect(find.byType(ResultsHero));
      final headline = tester.getRect(find.byType(ResultsHeadline));
      final card = tester.getRect(find.byType(ResultsComparisonCard));
      final board = tester.getRect(find.byType(ResultsLeaderboard));
      expect(hero.top, closeTo(0, near), reason: 'no status bar here');
      expect(hero.height, closeTo(231, near));
      expect(headline.top, closeTo(hero.bottom + 16, near));
      expect(headline.height, closeTo(84, near), reason: 'spec: 84');
      expect(card.top, closeTo(headline.bottom + 12, near));
      expect(card.left, closeTo(16, near));
      expect(card.width, closeTo(428 - 32, near));
      expect(card.height, closeTo(118, near), reason: 'spec: 118');
      expect(board.top, closeTo(card.bottom + 12, near));
      expect(board.left, closeTo(16, near));
      expect(board.width, closeTo(428 - 32, near));
      // Chips 36 high, three that share the width.
      for (final scope in LeaderboardScope.values) {
        expect(tester.getSize(_chip(scope)).height, closeTo(36, near));
      }
    });

    testWidgets('the art is white up to the top of the screen', (tester) async {
      tester.view.padding = const FakeViewPadding(top: 62 * 3);
      tester.view.viewPadding = tester.view.padding;
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await openResults(tester);
      expect(
        tester.getRect(find.byType(ResultsHero)).top,
        closeTo(62, 0.5),
        reason: 'the inset of the status bar',
      );
    });

    testWidgets('keeps the buttons above the system navigation bar', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(bottom: 72);
      tester.view.viewPadding = tester.view.padding;
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await openResults(tester);
      expect(
        tester.getRect(_button('Done')).bottom,
        closeTo(926 - 24 - 28, 0.5),
        reason: 'the 24 dp inset is cleared',
      );
    });

    testWidgets('the page scrolls when it is taller than the screen', (
      tester,
    ) async {
      await openResults(tester, size: const Size(360, 640));
      final scroll = find.byType(SingleChildScrollView).first;
      expect(tester.getRect(find.byType(ResultsHero)).top, 0);
      await tester.drag(scroll, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(ResultsHero)).bottom, lessThan(231));
      // The buttons did not move.
      expect(tester.getRect(_button('Done')).bottom, closeTo(640 - 28, 0.5));
    });
  });

  group('QuizResultsScreen (132): the first load', () {
    testWidgets('shows a loader under a back bar while the attempt loads', (
      tester,
    ) async {
      final attempts = StubAttempts()..fetchGate = Completer<void>();
      await openResultsLoading(tester, attempts: attempts);
      expect(find.byType(AppLoader), findsOneWidget);
      expect(_back, findsOneWidget);
      expect(find.text('Nice work!'), findsNothing);
      expect(find.byType(ErrorState), findsNothing);
      expect(_button('Done'), findsNothing);

      attempts.fetchGate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppLoader), findsNothing);
      expect(find.text('Nice work!'), findsOneWidget);
      expect(_back, findsNothing, reason: 'the page has no bar');
    });

    testWidgets('an error shows the error state under the back bar', (
      tester,
    ) async {
      await openResults(tester, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(_back, findsOneWidget);
      expect(find.text('Nice work!'), findsNothing);
      expect(_button('Done'), findsNothing);
    });

    testWidgets('Try again asks again, and shows the page once it can', (
      tester,
    ) async {
      final attempts = StubAttempts(previous: finishedAttempt(correct: 12))
        ..failFetch = true;
      await openResults(tester, attempts: attempts);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(attempts.fetches, 1);

      // Still failing: the error stays.
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsOneWidget);
      expect(attempts.fetches, 2);

      attempts.failFetch = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsNothing);
      expect(find.text('Nice work!'), findsOneWidget);
      expect(find.text('16/20 · 80%'), findsOneWidget);
    });

    testWidgets('Try again shows a loader meanwhile', (tester) async {
      final attempts = StubAttempts()..failFetch = true;
      await openResults(tester, attempts: attempts);
      attempts
        ..failFetch = false
        ..fetchGate = Completer<void>();
      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(find.byType(AppLoader), findsOneWidget);
      expect(find.byType(ErrorState), findsNothing);
      attempts.fetchGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Nice work!'), findsOneWidget);
    });

    testWidgets('a previous attempt that fails to load fails the page', (
      tester,
    ) async {
      final attempts = StubAttempts()..failPrevious = true;
      await openResults(tester, attempts: attempts);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Nice work!'), findsNothing);
    });

    testWidgets('an attempt that does not exist is an error too', (
      tester,
    ) async {
      await openResults(tester, attemptId: 'no-such-attempt');
      expect(find.byType(ErrorState), findsOneWidget);
    });

    testWidgets('the back bar leaves the page', (tester) async {
      await openResults(tester, config: errorConfig);
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(find.byType(QuizResultsScreen), findsNothing);
      expect(location(tester), Routes.home);
    });
  });

  group('QuizResultsScreen (132): what the attempt makes of the card', () {
    testWidgets('a first attempt shows itself alone and earns nothing yet', (
      tester,
    ) async {
      // The sample's first attempt: 12/20, no points booked.
      await openResults(tester, attemptId: 'attempt-0');
      expect(find.text('Previous attempt'), findsNothing);
      expect(find.text('This attempt'), findsOneWidget);
      expect(find.text('12/20 · 60%'), findsOneWidget);
      expect(find.textContaining('percentage point'), findsNothing);
      expect(find.byType(AppProgressBar), findsOneWidget);
      expect(find.text('Nice work!'), findsOneWidget, reason: 'GAP-38');
      expect(find.byType(ResultsHeadline), findsOneWidget);
      expect(find.textContaining('study point'), findsNothing);
      expect(find.textContaining('XP'), findsNothing);
    });

    testWidgets(
      'a lower score keeps the design\'s words and has no points line',
      (tester) async {
        final attempts = StubAttempts(
          attempt: finishedAttempt(correct: 8, points: 4, xp: 20),
          previous: finishedAttempt(id: 'before'),
        );
        await openResults(tester, attempts: attempts);
        expect(find.text('Nice work!'), findsOneWidget);
        expect(find.text('16/20 · 80%'), findsOneWidget);
        expect(find.text('8/20 · 40%'), findsOneWidget);
        expect(find.textContaining('percentage point'), findsNothing);
        expect(
          tester.widget<AppProgressBar>(find.byType(AppProgressBar)).value,
          closeTo(0.4, 1e-9),
        );
      },
    );

    testWidgets('a perfect run fills the bar', (tester) async {
      final attempts = StubAttempts(
        attempt: finishedAttempt(correct: 20, points: 10, xp: 50),
        previous: finishedAttempt(id: 'before'),
      );
      await openResults(tester, attempts: attempts);
      expect(find.text('20/20 · 100%'), findsOneWidget);
      expect(
        find.text('+20 percentage points since last time'),
        findsOneWidget,
      );
      expect(
        tester.widget<AppProgressBar>(find.byType(AppProgressBar)).value,
        1,
      );
      expect(find.text('+10 study points'), findsOneWidget);
      expect(find.text('+50 XP'), findsOneWidget);
    });

    testWidgets('the empty scenario has no previous attempt to compare', (
      tester,
    ) async {
      await openResults(tester, config: emptyConfig);
      expect(find.text('Nice work!'), findsOneWidget);
      expect(find.text('Previous attempt'), findsNothing);
      expect(find.text('16/20 · 80%'), findsOneWidget);
      expect(find.textContaining('percentage point'), findsNothing);
    });
  });

  group('QuizResultsScreen (132): the leaderboard has its own states', () {
    testWidgets('loads on its own: the scores show while the rows load', (
      tester,
    ) async {
      final gate = Completer<void>();
      final leaderboard = StubLeaderboard()..before = holdCalls({1: gate});
      await openResultsInRouter(
        tester,
        leaderboard: leaderboard,
        settle: false,
      );
      expect(find.text('Nice work!'), findsOneWidget);
      expect(find.text('16/20 · 80%'), findsOneWidget);
      expect(_button('Done'), findsOneWidget);
      // Only the section waits.
      expect(find.byType(AppLoader), findsOneWidget);
      expect(_rows, findsNothing);
      expect(_chip(LeaderboardScope.friend), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppLoader), findsNothing);
      expect(_rows, findsNWidgets(4));
    });

    testWidgets('a failing leaderboard fails its section only', (tester) async {
      final leaderboard = StubLeaderboard()..before = failCalls({1});
      await openResults(tester, leaderboard: leaderboard);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(_rows, findsNothing);
      // Everything else is there.
      expect(find.text('Nice work!'), findsOneWidget);
      expect(find.text('+8 study points'), findsOneWidget);
      expect(find.text('16/20 · 80%'), findsOneWidget);
      expect(find.text('Class leaderboard'), findsOneWidget);
      expect(_chip(LeaderboardScope.friend), findsOneWidget);
      expect(_button('Review missed'), findsOneWidget);
      expect(_button('Done'), findsOneWidget);
    });

    testWidgets('Try again in the section loads the rows', (tester) async {
      final leaderboard = StubLeaderboard()..before = failCalls({1});
      await openResults(tester, leaderboard: leaderboard);
      await tester.ensureVisible(find.text('Try again'));
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsNothing);
      expect(_rows, findsNWidgets(4));
      expect(leaderboard.scopes, [
        LeaderboardScope.friend,
        LeaderboardScope.friend,
      ]);
    });

    testWidgets('an empty leaderboard says so in its section', (tester) async {
      await openResults(tester, config: emptyConfig);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No rankings yet'), findsOneWidget);
      expect(_rows, findsNothing);
      expect(find.text('First attempt counts for ranking'), findsNothing);
      expect(find.text('Nice work!'), findsOneWidget);
      expect(_button('Done'), findsOneWidget);
    });

    testWidgets('the leaderboard asks for the quiz of the attempt', (
      tester,
    ) async {
      final leaderboard = StubLeaderboard();
      await openResults(tester, leaderboard: leaderboard);
      expect(leaderboard.quizzes, [sampleQuizId]);
      expect(leaderboard.scopes, [LeaderboardScope.friend]);
    });
  });

  group('QuizResultsScreen (132): the chips', () {
    testWidgets('a chip lists the rows of its scope', (tester) async {
      final leaderboard = StubLeaderboard()
        ..rowsByScope[LeaderboardScope.classScope] = [
          sampleLeaderboard.first,
          sampleLeaderboard.last.copyWith(rank: 2),
        ];
      await openResults(tester, leaderboard: leaderboard);
      expect(_names(tester), hasLength(4));

      await _tapAndSettle(tester, _chip(LeaderboardScope.classScope));
      expect(_chosen(tester), LeaderboardScope.classScope);
      expect(_names(tester), ['Joshua Rosales', 'Owl_4821']);

      await _tapAndSettle(tester, _chip(LeaderboardScope.link));
      expect(_chosen(tester), LeaderboardScope.link);
      expect(_names(tester), hasLength(4));

      await _tapAndSettle(tester, _chip(LeaderboardScope.friend));
      expect(_chosen(tester), LeaderboardScope.friend);
      expect(leaderboard.scopes, [
        LeaderboardScope.friend,
        LeaderboardScope.classScope,
        LeaderboardScope.link,
        LeaderboardScope.friend,
      ]);
    });

    testWidgets('a tap on the chosen chip does not ask again', (tester) async {
      final leaderboard = StubLeaderboard();
      await openResults(tester, leaderboard: leaderboard);
      await _tapAndSettle(tester, _chip(LeaderboardScope.friend));
      await _tapAndSettle(tester, _chip(LeaderboardScope.link));
      await _tapAndSettle(tester, _chip(LeaderboardScope.link));
      expect(leaderboard.scopes, [
        LeaderboardScope.friend,
        LeaderboardScope.link,
      ]);
    });

    testWidgets('a loader stands in for the rows while a chip loads', (
      tester,
    ) async {
      final gate = Completer<void>();
      final leaderboard = StubLeaderboard()..before = holdCalls({2: gate});
      await openResults(tester, leaderboard: leaderboard);

      await _chooseWhileLoading(tester, LeaderboardScope.classScope);
      expect(find.byType(AppLoader), findsOneWidget);
      expect(_rows, findsNothing, reason: 'the old rows are gone');
      expect(_chosen(tester), LeaderboardScope.classScope, reason: 'at once');
      expect(find.text('Nice work!'), findsOneWidget);
      expect(
        tester.getRect(find.byType(AppLoader)).top,
        greaterThan(tester.getRect(_chip(LeaderboardScope.classScope)).bottom),
      );

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppLoader), findsNothing);
      expect(_rows, findsNWidgets(4));
    });

    testWidgets('a failed chip shows its own error, and can be tried again', (
      tester,
    ) async {
      final leaderboard = StubLeaderboard()..before = failCalls({2});
      await openResults(tester, leaderboard: leaderboard);
      await _tapAndSettle(tester, _chip(LeaderboardScope.classScope));
      expect(find.byType(ErrorState), findsOneWidget);
      expect(_chosen(tester), LeaderboardScope.classScope);
      expect(_rows, findsNothing);

      await _tapAndSettle(tester, find.text('Try again'));
      expect(find.byType(ErrorState), findsNothing);
      expect(_rows, findsNWidgets(4));
      expect(leaderboard.scopes, [
        LeaderboardScope.friend,
        LeaderboardScope.classScope,
        LeaderboardScope.classScope,
      ]);
    });

    testWidgets('another chip can be chosen while the rows show an error', (
      tester,
    ) async {
      final leaderboard = StubLeaderboard()..before = failCalls({2});
      await openResults(tester, leaderboard: leaderboard);
      await _tapAndSettle(tester, _chip(LeaderboardScope.classScope));
      expect(find.byType(ErrorState), findsOneWidget);
      await _tapAndSettle(tester, _chip(LeaderboardScope.link));
      expect(find.byType(ErrorState), findsNothing);
      expect(_chosen(tester), LeaderboardScope.link);
      expect(_rows, findsNWidgets(4));
    });

    testWidgets('a scope with nobody ranked says so', (tester) async {
      final leaderboard = StubLeaderboard()
        ..rowsByScope[LeaderboardScope.link] = const [];
      await openResults(tester, leaderboard: leaderboard);
      await _tapAndSettle(tester, _chip(LeaderboardScope.link));
      expect(find.byType(EmptyState), findsOneWidget);
      expect(_rows, findsNothing);
      expect(_chosen(tester), LeaderboardScope.link);
    });

    testWidgets('an older, slower scope does not replace the newest', (
      tester,
    ) async {
      final slow = Completer<void>();
      final leaderboard = StubLeaderboard()
        ..rowsByScope[LeaderboardScope.classScope] = [sampleLeaderboard.first]
        ..before = holdCalls({2: slow});
      await openResults(tester, leaderboard: leaderboard);
      await _chooseWhileLoading(tester, LeaderboardScope.classScope);
      await _tapAndSettle(tester, _chip(LeaderboardScope.link));
      slow.complete();
      await tester.pumpAndSettle();
      expect(_chosen(tester), LeaderboardScope.link);
      expect(_names(tester), hasLength(4));
    });
  });

  group('QuizResultsScreen (132): the buttons and links', () {
    testWidgets('"Review missed" opens the Mistake Bank, and Back returns', (
      tester,
    ) async {
      await openResults(tester);
      await _tapAndSettle(tester, _button('Review missed'));
      expect(location(tester), Routes.mistakeBank);
      expect(find.byType(MistakeBankScreen), findsOneWidget);

      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizResults('attempt-1'));
      expect(find.text('Nice work!'), findsOneWidget);
      expect(_rows, findsNWidgets(4), reason: 'the page is as it was');
    });

    testWidgets('"View all" opens the full leaderboard on the chosen chip', (
      tester,
    ) async {
      await openResults(tester);
      await _tapAndSettle(
        tester,
        find.byKey(ResultsLeaderboard.scopeKey(LeaderboardScope.link)),
      );
      await _tapAndSettle(tester, find.text('View all'));
      final page = tester.widget<LeaderboardScreen>(
        find.byType(LeaderboardScreen),
      );
      expect(page.scope, LeaderboardScope.link);
      expect(location(tester), Routes.leaderboard(page.quizId, scope: 'link'));

      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizResults('attempt-1'));
      expect(find.byType(LeaderboardScreen), findsNothing);
    });

    testWidgets('"Done" goes to the Play tab and leaves the results', (
      tester,
    ) async {
      await openResults(tester);
      await _tapAndSettle(tester, _button('Done'));
      expect(location(tester), Routes.play);
      expect(find.byType(PlayHubScreen), findsOneWidget);
      expect(find.byType(QuizResultsScreen), findsNothing);
    });

    testWidgets('"Done" works with the leaderboard still loading', (
      tester,
    ) async {
      final gate = Completer<void>();
      final leaderboard = StubLeaderboard()..before = holdCalls({1: gate});
      await openResultsInRouter(
        tester,
        leaderboard: leaderboard,
        settle: false,
      );
      await tester.tap(_button('Done'));
      await tester.pumpAndSettle();
      expect(find.text('play'), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('a double tap on "Review missed" opens one page', (
      tester,
    ) async {
      await openResults(tester);
      await tester.ensureVisible(_button('Review missed'));
      await tester.tap(_button('Review missed'));
      await tester.tap(_button('Review missed'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.mistakeBank);

      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizResults('attempt-1'));
      expect(find.byType(MistakeBankScreen), findsNothing, reason: 'only one');
    });

    testWidgets('a double tap on "View all" opens one page', (tester) async {
      await openResults(tester);
      await tester.ensureVisible(find.text('View all'));
      await tester.tap(find.text('View all'));
      await tester.tap(find.text('View all'), warnIfMissed: false);
      await tester.pumpAndSettle();
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizResults('attempt-1'));
    });

    testWidgets('a page opened can be opened again once it is closed', (
      tester,
    ) async {
      await openResults(tester);
      for (var i = 0; i < 2; i++) {
        await _tapAndSettle(tester, _button('Review missed'));
        expect(location(tester), Routes.mistakeBank);
        await tester.tap(_back);
        await tester.pumpAndSettle();
        expect(location(tester), Routes.quizResults('attempt-1'));
      }
    });

    testWidgets('the system back goes to where the run was opened from', (
      tester,
    ) async {
      await openResults(tester);
      router(tester).pop();
      await tester.pumpAndSettle();
      expect(find.byType(QuizResultsScreen), findsNothing);
      expect(location(tester), Routes.home);
    });
  });

  group('QuizResultsScreen (132): the ranking privacy sheet', () {
    testWidgets('the user\'s row opens it, with the profile\'s names', (
      tester,
    ) async {
      await openResults(tester);
      expect(_sheet, findsNothing);
      await _openSheet(tester);
      expect(find.text('How should you appear in rankings?'), findsOneWidget);
      expect(
        find.descendant(
          of: _option(RankingVisibility.displayName),
          matching: find.text('Bryan'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _option(RankingVisibility.nickname),
          matching: find.text('Owl_4821'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the identity tag of the row opens it as well', (tester) async {
      await openResults(tester);
      await _tapAndSettle(
        tester,
        find.descendant(of: _youRow, matching: find.text('You')),
      );
      expect(_sheet, findsOneWidget);
    });

    testWidgets('the other rows do not', (tester) async {
      await openResults(tester);
      for (var i = 1; i <= 3; i++) {
        final row = find.byKey(ValueKey('results-row-$i'));
        await tester.ensureVisible(row);
        await tester.tap(row, warnIfMissed: false);
        await tester.pumpAndSettle();
      }
      expect(_sheet, findsNothing);
    });

    testWidgets('shows the choice that is saved, and its preview', (
      tester,
    ) async {
      final profile = StubProfile(visibility: RankingVisibility.anonymous);
      await openResults(tester, profile: profile);
      await _openSheet(tester);
      expect(profile.visibilityFetches, 1);
      final sheet = tester.widget<RankingPrivacySheet>(_sheet);
      expect(sheet.selected, RankingVisibility.anonymous);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('ranking-preview')),
          matching: find.text('Anonymous Owl'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows a loader while the profile loads', (tester) async {
      final gate = Completer<void>();
      final profile = StubProfile()..beforeFetchProfile = () => gate.future;
      await openResults(tester, profile: profile);
      await tester.ensureVisible(_youRow);
      await tester.tap(_youRow);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(AppLoader), findsOneWidget);
      expect(_sheet, findsNothing);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppLoader), findsNothing);
      expect(_sheet, findsOneWidget);
    });

    testWidgets('an error with Try again, if the profile fails', (
      tester,
    ) async {
      var fail = true;
      final profile = StubProfile()
        ..beforeFetchProfile = () async {
          if (fail) throw stubFailure;
        };
      await openResults(tester, profile: profile);
      await _tapAndSettle(tester, _youRow);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(_sheet, findsNothing);

      fail = false;
      // The page behind has no "Try again" of its own: this is the sheet's.
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsNothing);
      expect(_sheet, findsOneWidget);
    });

    testWidgets('picking an option moves the radio and the preview', (
      tester,
    ) async {
      await openResults(tester);
      await _openSheet(tester);
      await tester.tap(_option(RankingVisibility.displayName));
      await tester.pumpAndSettle();
      expect(
        tester.widget<RankingPrivacySheet>(_sheet).selected,
        RankingVisibility.displayName,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('ranking-preview')),
          matching: find.text('Bryan'),
        ),
        findsOneWidget,
      );
      await tester.tap(_option(RankingVisibility.anonymous));
      await tester.pumpAndSettle();
      expect(
        tester.widget<RankingPrivacySheet>(_sheet).selected,
        RankingVisibility.anonymous,
      );
    });

    testWidgets(
      'Save stores the choice, closes the sheet, refreshes the rows',
      (tester) async {
        final profile = StubProfile();
        final leaderboard = StubLeaderboard();
        await openResults(tester, profile: profile, leaderboard: leaderboard);
        expect(_names(tester).last, 'Owl_4821');
        await _openSheet(tester);

        await tester.tap(_option(RankingVisibility.displayName));
        await tester.pumpAndSettle();
        // The rows come back with the user under the new name.
        leaderboard.rows = [...sampleLeaderboard.take(3), _youAsBryan];
        await tester.tap(_button('Save preference'));
        await tester.pumpAndSettle();

        expect(profile.saved, [RankingVisibility.displayName]);
        expect(_sheet, findsNothing, reason: 'closed');
        expect(find.byType(QuizResultsScreen), findsOneWidget);
        expect(leaderboard.scopes, [
          LeaderboardScope.friend,
          LeaderboardScope.friend,
        ]);
        expect(_names(tester).last, 'Bryan');
        expect(_chosen(tester), LeaderboardScope.friend);
      },
    );

    testWidgets('the rows refresh under the chip that is chosen', (
      tester,
    ) async {
      final profile = StubProfile();
      final leaderboard = StubLeaderboard();
      await openResults(tester, profile: profile, leaderboard: leaderboard);
      await _tapAndSettle(tester, _chip(LeaderboardScope.link));
      await _openSheet(tester);
      await tester.tap(_option(RankingVisibility.displayName));
      await tester.pumpAndSettle();
      await tester.tap(_button('Save preference'));
      await tester.pumpAndSettle();
      expect(leaderboard.scopes.last, LeaderboardScope.link);
      expect(_chosen(tester), LeaderboardScope.link);
    });

    testWidgets('busy: the button waits, a double tap saves once', (
      tester,
    ) async {
      final gate = Completer<void>();
      final profile = StubProfile()..beforeSave = (_) => gate.future;
      await openResults(tester, profile: profile);
      await _openSheet(tester);
      await tester.tap(_option(RankingVisibility.anonymous));
      await tester.pumpAndSettle();

      await tester.tap(_button('Save preference'));
      await tester.tap(_button('Save preference'), warnIfMissed: false);
      await tester.pump();
      expect(
        tester.widget<AppButton>(_button('Save preference')).onPressed,
        isNull,
      );
      expect(_sheet, findsOneWidget, reason: 'stays until it is done');
      expect(profile.attempts, [RankingVisibility.anonymous]);

      // The options wait too.
      await tester.tap(
        _option(RankingVisibility.displayName),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(
        tester.widget<RankingPrivacySheet>(_sheet).selected,
        RankingVisibility.anonymous,
      );

      gate.complete();
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(profile.saved, [RankingVisibility.anonymous]);
    });

    testWidgets('the back key and the scrim wait while the choice is saved', (
      tester,
    ) async {
      final gate = Completer<void>();
      final profile = StubProfile()..beforeSave = (_) => gate.future;
      await openResults(tester, profile: profile);
      await _openSheet(tester);
      await tester.tap(_option(RankingVisibility.anonymous));
      await tester.pumpAndSettle();
      await tester.tap(_button('Save preference'));
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_sheet, findsOneWidget);
      expect(find.byType(QuizResultsScreen), findsOneWidget);
      await tester.tapAt(const Offset(214, 20));
      await tester.pumpAndSettle();
      expect(_sheet, findsOneWidget, reason: 'the scrim waits too');

      gate.complete();
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(find.byType(QuizResultsScreen), findsOneWidget);
    });

    testWidgets(
      'a failed save keeps the sheet, with a notice, and tries again',
      (tester) async {
        final profile = StubProfile()..beforeSave = failSaves({1});
        await openResults(tester, profile: profile);
        await _openSheet(tester);
        await tester.tap(_option(RankingVisibility.displayName));
        await tester.pumpAndSettle();

        await tester.tap(_button('Save preference'));
        await tester.pumpAndSettle();
        expect(_sheet, findsOneWidget);
        expect(find.byType(AppAlert), findsOneWidget);
        expect(find.text("Couldn't save your preference"), findsOneWidget);
        expect(profile.saved, isEmpty);
        expect(
          tester.widget<AppButton>(_button('Save preference')).onPressed,
          isNotNull,
        );
        expect(
          tester.widget<RankingPrivacySheet>(_sheet).selected,
          RankingVisibility.displayName,
          reason: 'the pick is kept',
        );

        await tester.tap(_button('Save preference'));
        await tester.pumpAndSettle();
        expect(_sheet, findsNothing);
        expect(profile.saved, [RankingVisibility.displayName]);
        expect(profile.attempts, hasLength(2));
      },
    );

    testWidgets('saving what is saved closes the sheet and asks nothing', (
      tester,
    ) async {
      final profile = StubProfile();
      final leaderboard = StubLeaderboard();
      await openResults(tester, profile: profile, leaderboard: leaderboard);
      await _openSheet(tester);
      await tester.tap(_button('Save preference'));
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(profile.attempts, isEmpty);
      expect(leaderboard.scopes, hasLength(1), reason: 'no refresh');
    });

    testWidgets('closing the sheet by its scrim saves nothing', (tester) async {
      final profile = StubProfile();
      await openResults(tester, profile: profile);
      await _openSheet(tester);
      await tester.tap(_option(RankingVisibility.displayName));
      await tester.pumpAndSettle();

      await tester.tapAt(const Offset(214, 20));
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(profile.attempts, isEmpty);
      expect(find.byType(QuizResultsScreen), findsOneWidget);
    });

    testWidgets('the back key closes the sheet, not the page', (tester) async {
      await openResults(tester);
      await _openSheet(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(find.byType(QuizResultsScreen), findsOneWidget);
    });

    testWidgets('opened again, it shows the choice that was saved', (
      tester,
    ) async {
      final profile = StubProfile();
      await openResults(tester, profile: profile);
      await _openSheet(tester);
      await tester.tap(_option(RankingVisibility.anonymous));
      await tester.pumpAndSettle();
      await tester.tap(_button('Save preference'));
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);

      await _openSheet(tester);
      expect(
        tester.widget<RankingPrivacySheet>(_sheet).selected,
        RankingVisibility.anonymous,
      );
    });

    testWidgets('a double tap on the row opens one sheet', (tester) async {
      await openResults(tester);
      await tester.ensureVisible(_youRow);
      await tester.tap(_youRow);
      await tester.tap(_youRow, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(_sheet, findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing, reason: 'there was only one');
      expect(find.byType(QuizResultsScreen), findsOneWidget);
    });

    testWidgets('the row opens it again once it is closed', (tester) async {
      await openResults(tester);
      for (var i = 0; i < 2; i++) {
        await _openSheet(tester);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(_sheet, findsNothing);
      }
    });
  });

  group('QuizResultsScreen (132): screen readers', () {
    testWidgets('the user\'s row is a button, the others are not', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await openResults(tester);
      expect(
        tester.getSemantics(_youRow),
        isSemantics(
          label: 'Rank 4, Owl_4821, You, 6:59, 80%, 16 of 20 correct',
          hint: 'Choose how you appear in rankings',
          isButton: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.byKey(const ValueKey('results-row-2'))),
        isSemantics(
          label: 'Rank 2, Big Mac, Nickname, 5:03, 95%, 19 of 20 correct',
        ),
      );
      handle.dispose();
    });

    testWidgets('"Nice work!" is a heading', (tester) async {
      final handle = tester.ensureSemantics();
      await openResults(tester);
      expect(
        tester.getSemantics(find.text('Nice work!')),
        isSemantics(label: 'Nice work!', isHeader: true),
      );
      handle.dispose();
    });

    testWidgets('the art is left out for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await openResults(tester);
      expect(
        find.descendant(
          of: find.byType(ResultsHero),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
      handle.dispose();
    });
  });

  group('QuizResultsScreen (132): leaving', () {
    testWidgets('leaving while the attempt loads does not throw', (
      tester,
    ) async {
      final attempts = StubAttempts()..fetchGate = Completer<void>();
      await openResultsLoading(tester, attempts: attempts);
      expect(find.byType(AppLoader), findsOneWidget);
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(find.byType(QuizResultsScreen), findsNothing);
      attempts.fetchGate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(location(tester), Routes.home);
    });

    testWidgets('leaving while the leaderboard loads does not throw', (
      tester,
    ) async {
      final gate = Completer<void>();
      final leaderboard = StubLeaderboard()..before = holdCalls({1: gate});
      final small = await openResultsInRouter(
        tester,
        leaderboard: leaderboard,
        deepLink: false,
        settle: false,
      );
      expect(find.byType(AppLoader), findsOneWidget);
      small.pop();
      await tester.pumpAndSettle();
      expect(find.text('start'), findsOneWidget);
      gate.completeError(stubFailure);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('leaving while a save runs lets it finish', (tester) async {
      final gate = Completer<void>();
      final profile = StubProfile()..beforeSave = (_) => gate.future;
      final leaderboard = StubLeaderboard();
      await openResults(tester, profile: profile, leaderboard: leaderboard);
      await _openSheet(tester);
      await tester.tap(_option(RankingVisibility.anonymous));
      await tester.pumpAndSettle();
      await tester.tap(_button('Save preference'));
      await tester.pump();

      // Dragged away: the page and the sheet go, the save does not.
      router(tester).go(Routes.home);
      await tester.pumpAndSettle();
      expect(find.byType(QuizResultsScreen), findsNothing);
      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(profile.saved, [RankingVisibility.anonymous]);
    });

    testWidgets('Back with nothing under the page goes to the Play tab', (
      tester,
    ) async {
      final attempts = StubAttempts()..failFetch = true;
      await openResultsInRouter(tester, attempts: attempts);
      expect(find.byType(ErrorState), findsOneWidget);
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(find.text('play'), findsOneWidget);
    });

    testWidgets('Back with a page under it pops to that page', (tester) async {
      final attempts = StubAttempts()..failFetch = true;
      await openResultsInRouter(tester, attempts: attempts, deepLink: false);
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(find.text('start'), findsOneWidget);
      expect(find.text('play'), findsNothing);
    });

    testWidgets('the buttons and the link lead to the pages the design names', (
      tester,
    ) async {
      final small = await openResultsInRouter(tester);
      await _tapAndSettle(tester, _button('Review missed'));
      expect(find.text('mistakes'), findsOneWidget);
      small.pop();
      await tester.pumpAndSettle();

      await _tapAndSettle(tester, find.text('View all'));
      expect(find.text('leaderboard'), findsOneWidget);
      small.pop();
      await tester.pumpAndSettle();

      await _tapAndSettle(tester, _button('Done'));
      expect(find.text('play'), findsOneWidget);
      expect(find.byType(QuizResultsScreen), findsNothing);
    });
  });

  group('QuizResultsScreen (132): layout', () {
    // The page alone, so a layout failure is this screen's and not Home's.
    for (final size in resultsSizes) {
      for (final scale in [1.0, largeText]) {
        final where =
            '${size.width.toInt()}×${size.height.toInt()}, text ×$scale';

        testWidgets('the page does not overflow at $where', (tester) async {
          await openResultsInRouter(tester, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          expect(find.text('Nice work!'), findsOneWidget);
          // The buttons stay on screen, whatever the text size.
          for (final label in ['Review missed', 'Done']) {
            final button = tester.getRect(_button(label));
            expect(
              button.bottom,
              lessThanOrEqualTo(size.height),
              reason: label,
            );
            expect(button.left, greaterThanOrEqualTo(0), reason: label);
            expect(button.right, lessThanOrEqualTo(size.width), reason: label);
          }
          // Everything can be scrolled to.
          for (final finder in [
            _youRow,
            find.text('First attempt counts for ranking'),
            _chip(LeaderboardScope.link),
          ]) {
            await tester.ensureVisible(finder);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
          // Choosing each chip stays within the screen too.
          for (final scope in LeaderboardScope.values) {
            await _tapAndSettle(tester, _chip(scope));
            expect(tester.takeException(), isNull, reason: '$scope');
          }
        });

        testWidgets('the buttons do not cut their words at $where', (
          tester,
        ) async {
          await openResultsInRouter(tester, size: size, textScale: scale);
          final review = tester.getRect(_button('Review missed'));
          final label = tester.getRect(find.text('Review missed'));
          expect(label.width, lessThanOrEqualTo(review.width));
          // Stacked or side by side, they never overlap.
          final done = tester.getRect(_button('Done'));
          expect(review.overlaps(done), isFalse);
        });

        testWidgets('the empty page fits at $where', (tester) async {
          await openResultsInRouter(
            tester,
            size: size,
            textScale: scale,
            config: emptyConfig,
          );
          expect(find.byType(EmptyState), findsOneWidget);
          expect(tester.takeException(), isNull);
        });

        testWidgets('the error state fits at $where', (tester) async {
          await openResultsInRouter(
            tester,
            size: size,
            textScale: scale,
            config: errorConfig,
          );
          expect(find.byType(ErrorState), findsOneWidget);
          expect(tester.takeException(), isNull);
        });

        testWidgets('the first-load loader fits at $where', (tester) async {
          final attempts = StubAttempts()..fetchGate = Completer<void>();
          await openResultsInRouter(
            tester,
            size: size,
            textScale: scale,
            attempts: attempts,
            settle: false,
          );
          expect(find.byType(AppLoader), findsOneWidget);
          expect(tester.takeException(), isNull);
          attempts.fetchGate!.complete();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });

        testWidgets('the leaderboard states fit at $where', (tester) async {
          final gate = Completer<void>();
          final leaderboard = StubLeaderboard()
            ..before = (call, scope) async {
              if (call == 1) await gate.future; // loading
              if (call == 2) throw stubFailure; // failed
            };
          await openResultsInRouter(
            tester,
            size: size,
            textScale: scale,
            leaderboard: leaderboard,
            settle: false,
          );
          expect(find.byType(AppLoader), findsOneWidget);
          expect(tester.takeException(), isNull);

          gate.complete();
          await tester.pumpAndSettle();
          expect(_rows, findsNWidgets(4));
          expect(tester.takeException(), isNull);

          await _tapAndSettle(tester, _chip(LeaderboardScope.classScope));
          expect(find.byType(ErrorState), findsOneWidget);
          expect(tester.takeException(), isNull);
        });

        testWidgets('the sheet fits at $where', (tester) async {
          await openResultsInRouter(tester, size: size, textScale: scale);
          await _openSheet(tester);
          expect(tester.takeException(), isNull);
          final save = tester.getRect(_button('Save preference'));
          expect(save.bottom, lessThanOrEqualTo(size.height));
          expect(save.left, greaterThanOrEqualTo(0));
          expect(save.right, lessThanOrEqualTo(size.width));
        });

        testWidgets('the sheet with a failed save fits at $where', (
          tester,
        ) async {
          final profile = StubProfile()..beforeSave = failSaves({1});
          await openResultsInRouter(
            tester,
            size: size,
            textScale: scale,
            profile: profile,
          );
          await _openSheet(tester);
          await tester.tap(_option(RankingVisibility.displayName));
          await tester.pumpAndSettle();
          await tester.tap(_button('Save preference'));
          await tester.pumpAndSettle();
          expect(find.byType(AppAlert), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
