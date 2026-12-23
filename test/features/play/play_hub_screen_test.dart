import 'dart:async';

import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/app_bottom_nav.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/coming_soon_screen.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/login_reward.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/models/wallet.dart';
import 'package:classmeet/features/play/presentation/screens/play_hub_screen.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_setup_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/choose_quiz_sheet.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_continue_banner.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_login_rewards.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_quiz_row.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_quiz_types.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_sheets.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_stat_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import 'play_hub_test_helpers.dart';

/// Tall enough for the whole page, so every part can be tapped unscrolled.
const _tall = Size(428, 1700);

const _sampleId = 'intro-computing';

Finder _type(PlayHubChoice choice) =>
    find.byKey(PlayHubQuizTypes.cardKey(choice));
Finder _row(String id) => find.byKey(ValueKey('play-hub-quiz-$id'));

/// Picks the quiz [id] on the "Choose a quiz" sheet (D-39).
Future<void> _pickQuiz(WidgetTester tester, [String id = _sampleId]) async {
  expect(find.byType(ChooseQuizSheet), findsOneWidget);
  await tester.tap(find.byKey(ChooseQuizSheet.rowKey(id)));
  await tester.pumpAndSettle();
}

final _playNow = find.widgetWithText(TextButton, 'Play now');
final _gamepad = find.byKey(const ValueKey('play-hub-gamepad'));
final _retry = find.text('Try again');

/// The stat card of [tone].
Finder _stat(PlayHubStatTone tone) =>
    find.byWidgetPredicate((w) => w is PlayHubStatCard && w.tone == tone);

/// A week with [claimed] claimed days and [today] as the current day.
LoginRewardWeek _week(int claimed, {int? today}) => LoginRewardWeek(
  currentDay: today ?? claimed,
  days: [
    for (var d = 1; d <= 7; d++)
      LoginRewardDay(
        day: d,
        isClaimed: d <= claimed,
        rewardStudyPoints: d,
        isGift: d == 7,
      ),
  ],
);

void main() {
  setUpAll(loadAppFonts);

  group('PlayHubScreen (122): what it shows', () {
    testWidgets(
      'the title, the balances, the rewards, the banner, the quiz types '
      'and the quizzes from the fakes',
      (tester) async {
        await pumpPlayHub(tester, size: _tall);

        expect(find.byType(PlayHubScreen), findsOneWidget);
        expect(find.text("Let's play!"), findsOneWidget);
        expect(find.text('Make every study session count.'), findsOneWidget);

        // The two balances (the wallet's 300 points and 24 talons).
        expect(find.text('Study points'), findsOneWidget);
        expect(find.text('300'), findsOneWidget);
        expect(find.text('Keep practicing!'), findsOneWidget);
        expect(find.text('Talon credits'), findsOneWidget);
        expect(find.text('24'), findsOneWidget);
        expect(find.text('For AI features'), findsOneWidget);

        // The login rewards: day 3 of 7 with three claimed.
        expect(find.text('Daily login rewards'), findsOneWidget);
        expect(find.text('Day 3 of 7'), findsOneWidget);
        for (var n = 1; n <= 7; n++) {
          expect(find.text('Day $n'), findsOneWidget, reason: 'day $n');
        }
        expect(find.byIcon(AppIcons.check), findsNWidgets(3));

        // The banner offers the fake's quiz (INC-5: not the design's C one).
        expect(find.text('READY FOR A CHALLENGE?'), findsOneWidget);
        expect(find.text('Continue your quiz'), findsOneWidget);
        expect(
          find.text('Intro to Computing Quiz · 20 questions'),
          findsOneWidget,
        );
        expect(_playNow, findsOneWidget);

        // The three quiz types (D-37), with their captions.
        expect(find.text('Choose your quiz type'), findsOneWidget);
        expect(find.text('3 types'), findsOneWidget);
        expect(find.text('Classic'), findsOneWidget);
        expect(find.text('Game mode'), findsOneWidget);
        for (final choice in PlayHubChoice.values) {
          expect(
            find.descendant(
              of: _type(choice),
              matching: find.text(choice.label),
            ),
            findsOneWidget,
            reason: choice.name,
          );
          expect(
            find.descendant(
              of: _type(choice),
              matching: find.text(choice.caption),
            ),
            findsOneWidget,
            reason: choice.name,
          );
        }

        // My quizzes: the fake's one quiz.
        expect(find.text('My quizzes'), findsOneWidget);
        expect(find.text('View all'), findsOneWidget);
        expect(
          find.descendant(
            of: _row(_sampleId),
            matching: find.text('Intro to Computing Quiz'),
          ),
          findsOneWidget,
        );
        expect(richLine('ITE13 · 20 questions · Best 85%'), findsOneWidget);
      },
    );

    testWidgets('the Play tab is current in the shell, with no greeting', (
      tester,
    ) async {
      await pumpPlayHub(tester);

      expect(find.byType(AppBottomNav), findsOneWidget);
      expect(
        tester.widget<AppBottomNav>(find.byType(AppBottomNav)).currentIndex,
        AppBottomNavTab.play.index,
      );
      // 122 draws its own title in place of the greeting header.
      expect(find.textContaining('Good evening'), findsNothing);
      expect(find.bySemanticsLabel('Notifications'), findsNothing);
    });

    testWidgets('the balances follow the wallet', (tester) async {
      final wallet = StubWallet(
        wallet: const Wallet(talons: 7, studyPoints: 1280),
      );
      await pumpPlayHub(
        tester,
        size: _tall,
        overrides: stubOverrides(wallet: wallet),
      );

      expect(
        tester.widget<PlayHubStatCard>(_stat(PlayHubStatTone.points)).value,
        1280,
      );
      expect(
        tester.widget<PlayHubStatCard>(_stat(PlayHubStatTone.talons)).value,
        7,
      );
      expect(find.text('1280'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
    });

    testWidgets('the rewards follow the week', (tester) async {
      final quests = StubQuests(week: _week(5, today: 6));
      await pumpPlayHub(
        tester,
        size: _tall,
        overrides: stubOverrides(quests: quests),
      );

      expect(find.text('Day 6 of 7'), findsOneWidget);
      expect(find.byIcon(AppIcons.check), findsNWidgets(5));
    });

    testWidgets('the banner and the list follow the quizzes', (tester) async {
      final quizzes = StubQuizzes(
        quizzes: [
          quiz('a', title: 'Binary basics', questions: 10, best: null),
          quiz('b', title: 'Logic gates', ai: true),
        ],
        continueQuiz: quiz('b', title: 'Logic gates'),
      );
      await pumpPlayHub(
        tester,
        size: _tall,
        overrides: stubOverrides(quizzes: quizzes),
      );

      expect(find.text('Logic gates · 20 questions'), findsOneWidget);
      // Newest first, as the repository gives them; the AI one has the
      // clipboard, the manual one the pen; a quiz not taken has no best.
      expect(
        tester.getTopLeft(_row('a')).dy,
        lessThan(tester.getTopLeft(_row('b')).dy),
      );
      expect(richLine('ITE13 · 10 questions'), findsOneWidget);
      expect(richLine('ITE13 · 20 questions · Best 85%'), findsOneWidget);
      expect(
        find.descendant(
          of: _row('b'),
          matching: find.byIcon(AppIcons.clipboardCheck),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _row('a'),
          matching: find.byIcon(AppIcons.squarePen),
        ),
        findsOneWidget,
      );
    });

    testWidgets('My quizzes lists the first three', (tester) async {
      final quizzes = StubQuizzes(
        quizzes: [for (var i = 1; i <= 5; i++) quiz('q$i')],
      );
      await pumpPlayHub(
        tester,
        size: _tall,
        overrides: stubOverrides(quizzes: quizzes),
      );

      expect(find.byType(PlayHubQuizRow), findsNWidgets(3));
      for (final id in ['q1', 'q2', 'q3']) {
        expect(_row(id), findsOneWidget, reason: id);
      }
      expect(_row('q4'), findsNothing);
      expect(find.text('View all'), findsOneWidget);
    });
  });

  group('PlayHubScreen (122): empty, error and loading', () {
    testWidgets('empty: the balances and the quiz types stay, the rest is '
        'left '
        'out', (tester) async {
      await pumpPlayHub(tester, config: emptyConfig, size: _tall);

      expect(tester.takeException(), isNull);
      expect(find.text("Let's play!"), findsOneWidget);
      expect(find.text('Study points'), findsOneWidget);
      expect(find.text('Talon credits'), findsOneWidget);
      for (final choice in PlayHubChoice.values) {
        expect(_type(choice), findsOneWidget, reason: choice.name);
      }
      // No week, no quiz to continue, no quizzes.
      expect(find.byType(PlayHubLoginRewards), findsNothing);
      expect(find.text('Daily login rewards'), findsNothing);
      expect(find.byType(PlayHubContinueBanner), findsNothing);
      expect(find.text('Continue your quiz'), findsNothing);
      expect(find.text('My quizzes'), findsNothing);
      expect(find.text('View all'), findsNothing);
      expect(find.byType(ErrorState), findsNothing);
    });

    testWidgets('error: a retryable error under the title', (tester) async {
      await pumpPlayHub(tester, config: errorConfig);

      expect(tester.takeException(), isNull);
      expect(find.text("Let's play!"), findsOneWidget);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.byType(PlayHubStatCard), findsNothing);
      expect(find.byType(PlayHubQuizTypes), findsNothing);
      expect(find.text('My quizzes'), findsNothing);

      await tester.tap(_retry);
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('error: retrying after the data comes back shows the page', (
      tester,
    ) async {
      final wallet = StubWallet()..fail = true;
      await pumpPlayHub(
        tester,
        size: _tall,
        overrides: stubOverrides(wallet: wallet),
      );
      expect(find.byType(ErrorState), findsOneWidget);
      final calls = wallet.calls;

      wallet.fail = false;
      await tester.tap(_retry);
      await tester.pumpAndSettle();
      expect(wallet.calls, greaterThan(calls));
      expect(find.byType(ErrorState), findsNothing);
      expect(find.text('300'), findsOneWidget);
      expect(find.byType(PlayHubQuizTypes), findsOneWidget);
    });

    testWidgets('error: the quizzes failing fails the page', (tester) async {
      final quizzes = StubQuizzes()..failList = true;
      await pumpPlayHub(tester, overrides: stubOverrides(quizzes: quizzes));

      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.byType(PlayHubStatCard), findsNothing);
    });

    testWidgets('error: only the extras failing leaves their parts out', (
      tester,
    ) async {
      final quizzes = StubQuizzes()..failContinue = true;
      final quests = StubQuests()..fail = true;
      await pumpPlayHub(
        tester,
        size: _tall,
        overrides: stubOverrides(quizzes: quizzes, quests: quests),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorState), findsNothing);
      expect(find.byType(PlayHubContinueBanner), findsNothing);
      expect(find.byType(PlayHubLoginRewards), findsNothing);
      // The rest of the page is all there.
      expect(find.byType(PlayHubStatCard), findsNWidgets(2));
      expect(find.byType(PlayHubQuizTypes), findsOneWidget);
      expect(_row(_sampleId), findsOneWidget);
    });

    testWidgets('loading: the title and a loader, then the page', (
      tester,
    ) async {
      const latency = Duration(milliseconds: 500);
      await pumpHubAlone(
        tester,
        config: const FakeConfig(latency: latency),
        settle: false,
      );

      expect(find.text("Let's play!"), findsOneWidget);
      expect(find.byType(AppLoader), findsOneWidget);
      expect(find.byType(PlayHubStatCard), findsNothing);
      expect(find.byType(PlayHubQuizTypes), findsNothing);
      expect(find.byType(ErrorState), findsNothing);

      await tester.pump(latency);
      await tester.pumpAndSettle();
      expect(find.byType(AppLoader), findsNothing);
      expect(find.byType(PlayHubStatCard), findsNWidgets(2));
      expect(find.byType(PlayHubQuizTypes), findsOneWidget);
      // The Semester Rush invites (D-36) load once the page is in.
      await tester.pump(latency);
      await tester.pumpAndSettle();
    });

    testWidgets('loading: the page waits for the slowest part, so nothing '
        'jumps', (tester) async {
      final quizzes = StubQuizzes(continueQuiz: quiz(_sampleId))
        ..listGate = Completer<void>();
      await pumpHubAlone(
        tester,
        overrides: stubOverrides(quizzes: quizzes),
        settle: false,
      );
      await tester.pump(const Duration(milliseconds: 100));

      // The wallet, the week and the banner's quiz are in; the list is not.
      expect(find.byType(AppLoader), findsOneWidget);
      expect(find.byType(PlayHubStatCard), findsNothing);
      expect(find.byType(PlayHubContinueBanner), findsNothing);

      quizzes.listGate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppLoader), findsNothing);
      expect(find.byType(PlayHubStatCard), findsNWidgets(2));
      expect(find.byType(PlayHubContinueBanner), findsOneWidget);
      expect(_row(_sampleId), findsOneWidget);
    });
  });

  group('PlayHubScreen (122): where it goes', () {
    testWidgets('Standard asks for the quiz, then its question types', (
      tester,
    ) async {
      await pumpPlayHub(tester, size: _tall);

      await tester.tap(_type(PlayHubChoice.standard));
      await tester.pumpAndSettle();
      expect(find.byType(QuizFormatSheet), findsNothing);
      expect(
        find.text('Pick one of your quizzes to play in Standard.'),
        findsOneWidget,
      );
      await _pickQuiz(tester);
      expect(find.byType(QuizFormatSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(QuizFormatSheet),
          matching: find.text(QuizFormatSheet.title),
        ),
        findsOneWidget,
      );
      for (final format in QuizFormat.values) {
        expect(
          find.byKey(QuizFormatSheet.rowKey(format)),
          findsOneWidget,
          reason: format.name,
        );
      }
      expect(find.text('20 questions'), findsNWidgets(2));
      expect(find.text('15 questions'), findsOneWidget);
      expect(location(tester), Routes.play);
    });

    for (final format in QuizFormat.values) {
      testWidgets('${format.label} opens the setup in that type', (
        tester,
      ) async {
        await pumpPlayHub(tester, size: _tall);

        await tester.tap(_type(PlayHubChoice.standard));
        await tester.pumpAndSettle();
        await _pickQuiz(tester);
        await tester.tap(find.byKey(QuizFormatSheet.rowKey(format)));
        await tester.pumpAndSettle();
        expect(
          location(tester),
          Routes.quizSetup(_sampleId, mode: 'standard', format: format.name),
        );
        final setup = tester.widget<QuizSetupScreen>(
          find.byType(QuizSetupScreen),
        );
        expect((setup.mode, setup.format), (GameMode.standard, format));
      });
    }

    for (final choice in [PlayHubChoice.solo, PlayHubChoice.friends]) {
      for (final mode in choice.group.modes) {
        testWidgets('${choice.label} → ${mode.label}', (tester) async {
          await pumpPlayHub(tester, size: _tall);

          await tester.tap(_type(choice));
          await tester.pumpAndSettle();
          expect(find.byType(GameGroupSheet), findsOneWidget);
          expect(find.text(choice.label), findsNWidgets(2));
          for (final listed in choice.group.modes) {
            expect(
              find.byKey(GameGroupSheet.rowKey(listed)),
              findsOneWidget,
              reason: listed.name,
            );
          }
          await tester.tap(find.byKey(GameGroupSheet.rowKey(mode)));
          await tester.pumpAndSettle();
          // Nothing opens until a quiz is picked (D-39).
          expect(location(tester), Routes.play);
          expect(find.text(ChooseQuizSheet.captionOf(mode)), findsOneWidget);
          await _pickQuiz(tester);
          expect(
            location(tester),
            Routes.quizSetup(_sampleId, mode: mode.name),
          );
          expect(
            tester.widget<QuizSetupScreen>(find.byType(QuizSetupScreen)).mode,
            mode,
          );
        });
      }
    }

    testWidgets('With friends lists the Summit Climb preview (debug), which '
        'opens without a quiz', (tester) async {
      await pumpPlayHub(tester, size: _tall);

      await tester.tap(_type(PlayHubChoice.friends));
      await tester.pumpAndSettle();
      expect(find.text(GameGroupSheet.summitClimbTitle), findsOneWidget);
      expect(find.text(GameGroupSheet.summitClimbBadge), findsOneWidget);
      await tester.tap(find.byKey(GameGroupSheet.summitClimbKey));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.summitClimbPreview);
      expect(find.byType(GameGroupSheet), findsNothing);
    });

    testWidgets('Solo does not list the Summit Climb', (tester) async {
      await pumpPlayHub(tester, size: _tall);

      await tester.tap(_type(PlayHubChoice.solo));
      await tester.pumpAndSettle();
      expect(find.byKey(GameGroupSheet.summitClimbKey), findsNothing);
    });

    testWidgets('closing a sheet stays on the hub', (tester) async {
      await pumpPlayHub(tester, size: _tall);

      await tester.tap(_type(PlayHubChoice.solo));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(AppIcons.x));
      await tester.pumpAndSettle();
      expect(find.byType(GameGroupSheet), findsNothing);
      expect(location(tester), Routes.play);

      // And the cards still answer.
      await tester.tap(_type(PlayHubChoice.standard));
      await tester.pumpAndSettle();
      expect(find.byType(ChooseQuizSheet), findsOneWidget);

      // Closing the second and the third sheet stays too.
      await tester.tap(find.byIcon(AppIcons.x));
      await tester.pumpAndSettle();
      expect(find.byType(ChooseQuizSheet), findsNothing);
      expect(location(tester), Routes.play);
      await tester.tap(_type(PlayHubChoice.standard));
      await tester.pumpAndSettle();
      await _pickQuiz(tester);
      await tester.tap(find.byIcon(AppIcons.x));
      await tester.pumpAndSettle();
      expect(find.byType(QuizFormatSheet), findsNothing);
      expect(location(tester), Routes.play);
    });

    testWidgets('"Play now" opens the setup of the banner quiz', (
      tester,
    ) async {
      await pumpPlayHub(tester, size: _tall);

      await tester.tap(_playNow);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizSetup(_sampleId));
      expect(
        tester.widget<QuizSetupScreen>(find.byType(QuizSetupScreen)).mode,
        GameMode.standard,
      );
    });

    testWidgets('the gamepad button does the same', (tester) async {
      await pumpPlayHub(tester, size: _tall);

      await tester.tap(_gamepad);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizSetup(_sampleId));
    });

    testWidgets('"View all" opens Your quizzes (CS5)', (tester) async {
      await pumpPlayHub(tester, size: _tall);

      await tester.tap(find.text('View all'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.studyQuizzes);
      expect(find.byType(ComingSoonScreen), findsNothing);
    });

    testWidgets('a quiz row opens the setup of its quiz', (tester) async {
      final quizzes = StubQuizzes(quizzes: [quiz('a'), quiz('b')]);
      await pumpPlayHub(
        tester,
        size: _tall,
        overrides: stubOverrides(quizzes: quizzes),
      );

      await tester.tap(_row('b'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizSetup('b'));
      expect(find.byType(QuizSetupScreen), findsOneWidget);
    });

    testWidgets('the types play the picked quiz, not the banner\'s', (
      tester,
    ) async {
      final quizzes = StubQuizzes(
        quizzes: [for (var i = 1; i <= 5; i++) quiz('q$i')],
        continueQuiz: quiz('q2'),
      );
      await pumpPlayHub(
        tester,
        size: _tall,
        overrides: stubOverrides(quizzes: quizzes),
      );

      await tester.tap(_type(PlayHubChoice.solo));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(GameGroupSheet.rowKey(GameMode.bossFight)));
      await tester.pumpAndSettle();
      // All of them, not only the three the page lists, newest first.
      final rows = tester.widgetList<PlayHubQuizRow>(
        find.descendant(
          of: find.byType(ChooseQuizSheet),
          matching: find.byType(PlayHubQuizRow),
        ),
      );
      expect(rows.map((r) => r.quiz.id), ['q1', 'q2', 'q3', 'q4', 'q5']);
      await _pickQuiz(tester, 'q5');
      expect(location(tester), Routes.quizSetup('q5', mode: 'bossFight'));
    });

    testWidgets('the question types count the picked quiz', (tester) async {
      await pumpPlayHub(tester, size: _tall);

      await tester.tap(_type(PlayHubChoice.standard));
      await tester.pumpAndSettle();
      await _pickQuiz(tester, 'number-systems');
      expect(
        tester.widget<QuizFormatSheet>(find.byType(QuizFormatSheet)).quizId,
        'number-systems',
      );
      expect(find.text('10 questions'), findsWidgets);
      expect(find.text('20 questions'), findsNothing);
    });

    for (final choice in PlayHubChoice.values) {
      testWidgets('${choice.label} → "Create a quiz" opens the quiz wizard', (
        tester,
      ) async {
        await pumpPlayHub(tester, size: _tall);

        await tester.tap(_type(choice));
        await tester.pumpAndSettle();
        if (choice != PlayHubChoice.standard) {
          await tester.tap(
            find.byKey(GameGroupSheet.rowKey(choice.group.modes.first)),
          );
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text(ChooseQuizSheet.createLabel));
        await tester.pumpAndSettle();
        expect(location(tester), Routes.quizSource);
      });
    }

    for (final choice in PlayHubChoice.values) {
      testWidgets('with no quiz at all ${choice.label} opens the quiz wizard', (
        tester,
      ) async {
        await pumpPlayHub(tester, config: emptyConfig, size: _tall);

        await tester.tap(_type(choice));
        await tester.pumpAndSettle();
        expect(location(tester), Routes.quizSource);
      });
    }

    testWidgets('the balances and the rewards are not links', (tester) async {
      await pumpPlayHub(tester, size: _tall);

      await tester.tap(find.text('Talon credits'));
      await tester.tap(find.text('Study points'));
      await tester.tap(find.text('Daily login rewards'));
      await tester.tap(find.text('Day 4'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.play);
    });

    testWidgets('a double tap opens one page', (tester) async {
      await pumpPlayHub(tester, size: _tall);

      await tester.tap(_type(PlayHubChoice.solo));
      await tester.tap(_type(PlayHubChoice.solo));
      await tester.pumpAndSettle();
      expect(find.byType(GameGroupSheet), findsOneWidget);
      await tester.tap(find.byKey(GameGroupSheet.rowKey(GameMode.bossFight)));
      await tester.pumpAndSettle();
      await _pickQuiz(tester);
      expect(location(tester), startsWith('/play/setup/'));

      router(tester).pop();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.play);
      expect(find.byType(PlayHubScreen), findsOneWidget);
    });

    testWidgets('the Mistake Bank has no entry on the page (GAP-36)', (
      tester,
    ) async {
      await pumpPlayHub(tester, size: _tall);

      expect(find.textContaining('Mistake'), findsNothing);
      expect(find.textContaining('mistake'), findsNothing);
    });
  });

  group('PlayHubScreen (122): reloading', () {
    late StubWallet wallet;
    late StubQuizzes quizzes;
    late StubQuests quests;

    Future<void> open(WidgetTester tester, {Size size = _tall}) async {
      wallet = StubWallet();
      quizzes = StubQuizzes(continueQuiz: quiz(_sampleId));
      quests = StubQuests();
      await pumpPlayHub(
        tester,
        size: size,
        overrides: stubOverrides(
          quizzes: quizzes,
          wallet: wallet,
          quests: quests,
        ),
      );
    }

    /// The number of loads of every part of the page.
    List<int> loads() => [
      wallet.calls,
      quizzes.listCalls,
      quizzes.continueCalls,
      quests.calls,
    ];

    testWidgets('the first visit loads each part once', (tester) async {
      await open(tester);
      expect(loads(), [1, 1, 1, 1]);
    });

    testWidgets('coming back from a page reloads the page', (tester) async {
      await open(tester);
      await tester.tap(_playNow);
      await tester.pumpAndSettle();
      expect(loads(), [1, 1, 1, 1], reason: 'nothing reloads while away');

      wallet.wallet = const Wallet(talons: 30, studyPoints: 320);
      router(tester).pop();
      await tester.pumpAndSettle();
      expect(loads(), [2, 2, 2, 2]);
      // The new balances are on screen, and the page never fell back to its
      // loader.
      expect(find.text('320'), findsOneWidget);
      expect(find.text('30'), findsOneWidget);
      expect(find.byType(ErrorState), findsNothing);
    });

    testWidgets('a "Done" that goes to the tab reloads it too', (tester) async {
      await open(tester);
      await tester.tap(_playNow);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizSetup(_sampleId));

      // The results screen ends this way: go, not pop.
      router(tester).go(Routes.play);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.play);
      expect(loads(), [2, 2, 2, 2]);
    });

    testWidgets('a page that left by go lets the next tap open a page', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(_playNow);
      await tester.pumpAndSettle();
      router(tester).go(Routes.play);
      await tester.pumpAndSettle();

      await tester.tap(_type(PlayHubChoice.friends));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(GameGroupSheet.rowKey(GameMode.streakRun)));
      await tester.pumpAndSettle();
      await _pickQuiz(tester);
      expect(location(tester), Routes.quizSetup(_sampleId, mode: 'streakRun'));
    });

    testWidgets('showing the tab again reloads the page', (tester) async {
      await open(tester);

      router(tester).go(Routes.study);
      await tester.pumpAndSettle();
      expect(loads(), [1, 1, 1, 1], reason: 'nothing reloads while away');

      router(tester).go(Routes.play);
      await tester.pumpAndSettle();
      expect(loads(), [2, 2, 2, 2]);
    });

    testWidgets('pull to refresh reloads the page', (tester) async {
      await open(tester);

      await tester.fling(hubScroll, const Offset(0, 300), 1000);
      await tester.pumpAndSettle();
      expect(loads(), [2, 2, 2, 2]);
      expect(find.text('300'), findsOneWidget);
      expect(find.byType(PlayHubQuizTypes), findsOneWidget);
    });

    testWidgets('pull to refresh works on the empty page too', (tester) async {
      await pumpPlayHub(tester, config: emptyConfig, size: _tall);

      await tester.fling(hubScroll, const Offset(0, 300), 1000);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(PlayHubQuizTypes), findsOneWidget);
    });

    testWidgets('a failed reload keeps the page that was shown', (
      tester,
    ) async {
      await open(tester);

      quizzes.failList = true;
      wallet.fail = true;
      await tester.fling(hubScroll, const Offset(0, 300), 1000);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('300'), findsOneWidget);
      expect(find.byType(PlayHubQuizTypes), findsOneWidget);
    });
  });

  group('PlayHubScreen (122): layout', () {
    testWidgets('the rhythm of the frame: 16 padding and 10, 16 and 12 gaps', (
      tester,
    ) async {
      await pumpPlayHub(tester, size: _tall);

      final top = tester.getTopLeft(find.text("Let's play!")).dy;
      double at(Finder finder) => tester.getTopLeft(finder).dy - top;
      // The title block is 48 tall, then 10, the two 106 tall cards, 10, the
      // 122 tall rewards card, 12 and the 1 line, then 16 between blocks.
      expect(at(_stat(PlayHubStatTone.points)), 58);
      expect(at(find.byType(PlayHubLoginRewards)), 174);
      expect(at(find.byType(PlayHubContinueBanner)), 325);
      // The banner is 178 tall; the 24 tall header, 16, then each group's
      // 20 tall label, 8 and its 101 tall cards, 16 apart (D-37).
      expect(at(find.text('Choose your quiz type')), 519);
      expect(at(find.text('Classic')), 559);
      expect(at(_type(PlayHubChoice.standard)), 587);
      expect(at(find.text('Game mode')), 704);
      expect(at(_type(PlayHubChoice.solo)), 732);
      expect(at(_type(PlayHubChoice.friends)), 732);
      expect(at(find.text('My quizzes')), 849);
      // 12 between the header and the first row, which is 86 tall.
      expect(at(_row(_sampleId)), 885);
      expect(tester.getSize(_row(_sampleId)).height, 86);
    });

    testWidgets('the content fills the page less its 16 padding', (
      tester,
    ) async {
      await pumpPlayHub(tester, size: _tall);

      // The frame's 394 is its 426 inside the stroke less 32; a phone has no
      // stroke, so the content is 396 and the cards of a row are 194.
      expect(tester.getSize(find.byType(PlayHubLoginRewards)).width, 396);
      expect(tester.getSize(find.byType(PlayHubContinueBanner)).width, 396);
      expect(tester.getSize(_row(_sampleId)).width, 396);
      expect(tester.getSize(_stat(PlayHubStatTone.points)).width, 194);
      expect(tester.getSize(_type(PlayHubChoice.standard)).width, 396);
      expect(tester.getSize(_type(PlayHubChoice.solo)).width, 194);
      expect(tester.getTopLeft(_stat(PlayHubStatTone.points)).dx, 16);
      expect(tester.getTopLeft(_type(PlayHubChoice.solo)).dx, 16);
      expect(tester.getTopLeft(_type(PlayHubChoice.friends)).dx, 16 + 194 + 8);
    });

    for (final size in hubSizes) {
      for (final scale in [1.0, largeText]) {
        testWidgets('fits ${size.width.toInt()}x${size.height.toInt()} at text '
            '×$scale, and the last quiz can be reached', (tester) async {
          setTextScale(tester, scale);
          await pumpPlayHub(tester, size: size);
          expect(tester.takeException(), isNull);

          await reveal(tester, _row(_sampleId));
          expect(tester.takeException(), isNull);
          expect(
            tester.getRect(_row(_sampleId)).bottom,
            lessThanOrEqualTo(tester.getRect(find.byType(AppBottomNav)).top),
          );
          // The page scrolls on a short phone; the nav stays.
          expect(find.byType(AppBottomNav), findsOneWidget);
        });
      }
    }

    for (final choice in PlayHubChoice.values) {
      testWidgets('the ${choice.name} sheets fit 360x640 at text ×$largeText', (
        tester,
      ) async {
        setTextScale(tester, largeText);
        await pumpPlayHub(
          tester,
          size: const Size(360, 640),
          overrides: stubOverrides(
            quizzes: StubQuizzes(
              quizzes: [
                for (var i = 1; i <= 8; i++)
                  quiz('q$i', title: 'Week $i: Number Systems and Logic Quiz'),
              ],
            ),
          ),
        );
        await reveal(tester, _type(choice));
        await tester.tap(_type(choice));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (choice != PlayHubChoice.standard) {
          expect(find.byType(GameGroupSheet), findsOneWidget);
          final game = find.byKey(
            GameGroupSheet.rowKey(choice.group.modes.last),
          );
          await reveal(tester, game);
          await tester.tap(game);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        // The list scrolls to its last quiz; "Create a quiz" stays in view.
        expect(
          find.text(ChooseQuizSheet.createLabel).hitTestable(),
          findsOneWidget,
        );
        final last = find.byKey(ChooseQuizSheet.rowKey('q8'));
        await reveal(tester, last);
        expect(last.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (choice == PlayHubChoice.standard) {
          expect(find.byType(QuizFormatSheet), findsOneWidget);
        } else {
          expect(location(tester), startsWith('/play/setup/q8'));
        }
      });
    }

    testWidgets('a short phone scrolls the page and keeps the bar', (
      tester,
    ) async {
      await pumpPlayHub(tester, size: const Size(360, 640));

      final scroll = tester.state<ScrollableState>(
        find.descendant(of: hubScroll, matching: find.byType(Scrollable)),
      );
      expect(scroll.position.maxScrollExtent, greaterThan(0));
      expect(scroll.position.pixels, 0);
      await tester.drag(hubScroll, const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, scroll.position.maxScrollExtent);
      expect(find.byType(AppBottomNav), findsOneWidget);
    });

    testWidgets('a status bar pushes the title down', (tester) async {
      final padding = FakeViewPadding(top: 62 * tester.view.devicePixelRatio);
      tester.view
        ..padding = padding
        ..viewPadding = padding;
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await pumpPlayHub(tester, size: _tall);

      // 62 of status bar, then the page's 16.
      expect(tester.getTopLeft(find.text("Let's play!")).dy, 62 + 16);
    });
  });
}
