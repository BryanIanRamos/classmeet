import 'dart:async';

import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/app_progress_bar.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/app_answer_option.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_quest_repository.dart';
import 'package:classmeet/data/fakes/fake_wallet_repository.dart';
import 'package:classmeet/data/fakes/samples/quest_samples.dart';
import 'package:classmeet/data/models/quest.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/models/wallet.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/home/application/daily_quiz_controller.dart';
import 'package:classmeet/features/home/application/home_providers.dart';
import 'package:classmeet/features/home/presentation/screens/daily_quiz_screen.dart';
import 'package:classmeet/features/home/presentation/widgets/daily_quiz_answer_page.dart';
import 'package:classmeet/features/home/presentation/widgets/daily_quiz_counter.dart';
import 'package:classmeet/features/home/presentation/widgets/daily_quiz_footer.dart';
import 'package:classmeet/features/home/presentation/widgets/daily_quiz_info_card.dart';
import 'package:classmeet/features/home/presentation/widgets/daily_quiz_question_view.dart';
import 'package:classmeet/features/home/presentation/widgets/daily_quiz_reward_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'home_test_helpers.dart';

/// Today's quest with the reward still to earn. The sample quest is already
/// claimed (frame 14), so earning needs this one.
const _openQuest = Quest(
  id: dailyQuizQuestId,
  title: 'Daily General Knowledge Quiz',
  kind: QuestKind.daily,
  rewardStudyPoints: 25,
  done: 5,
  total: 7,
);

/// The quest fake with the sample quiz, told to fail or to be slow, that
/// counts what it was asked.
class _Quests extends FakeQuestRepository {
  _Quests({
    super.quests,
    this.quiz,
    this.failFetches = 0,
    this.failFinishes = 0,
    this.failQuests = false,
    this.finishDelay = Duration.zero,
  }) : super(FakeConfig.instant);

  /// Served instead of the sample quiz.
  final List<Question>? quiz;

  /// How many of the first quiz loads and finishes fail.
  final int failFetches;
  final int failFinishes;
  final bool failQuests;
  final Duration finishDelay;

  int fetchCalls = 0;
  int finishCalls = 0;
  int claimCalls = 0;

  @override
  Future<List<Quest>> fetchQuests() async {
    if (failQuests) throw const RepositoryException('quests offline');
    return super.fetchQuests();
  }

  @override
  Future<List<Question>> fetchDailyQuiz() async {
    if (++fetchCalls <= failFetches) {
      throw const RepositoryException('quiz offline');
    }
    return quiz ?? await super.fetchDailyQuiz();
  }

  @override
  Future<Quest> finishDailyQuiz() async {
    final calls = ++finishCalls;
    if (finishDelay > Duration.zero) await Future<void>.delayed(finishDelay);
    if (calls <= failFinishes) throw const RepositoryException('offline');
    return super.finishDailyQuiz();
  }

  @override
  Future<Quest> claimQuest(String questId) {
    claimCalls++;
    return super.claimQuest(questId);
  }
}

/// A wallet whose first earn call fails.
class _FlakyWallet extends FakeWalletRepository {
  _FlakyWallet() : super(FakeConfig.instant);

  int earnCalls = 0;

  @override
  Future<Wallet> earn({
    int talons = 0,
    int studyPoints = 0,
    int xp = 0,
    String? reason,
  }) async {
    if (++earnCalls == 1) throw const RepositoryException('wallet offline');
    return super.earn(
      talons: talons,
      studyPoints: studyPoints,
      xp: xp,
      reason: reason,
    );
  }
}

/// Two questions whose text is long everywhere, for the narrow screens. The
/// right option is B.
final _longQuiz = [
  for (var i = 1; i <= 2; i++)
    Question(
      id: 'long-$i',
      prompt:
          'Which of the following statements about the long and winding '
          'history of the Philippine archipelago, from the first settlers to '
          'the present day, is the most accurate one of them all?',
      category: 'Understanding the Self, Society and the Modern World',
      options: [
        for (final n in ['first', 'second', 'third', 'fourth'])
          'The $n answer, phrased in a deliberately long way so that it has '
              'to wrap over several lines on a small screen',
      ],
      correctIndex: 1,
      explanation:
          'The second answer is the right one because the explanation says '
          'so at some length, and it has to wrap over several lines too.',
    ),
];

const _idle = AppAnswerOptionState.idle;
const _picked = AppAnswerOptionState.selected;

/// The sample quiz's right options, question by question: A, A, A, C, D.
List<int> get _right => [for (final q in dailyQuizQuestions) q.correctIndex];

String _label(int question, int option, [List<Question>? quiz]) =>
    DailyQuizQuestionView.optionLabel(
      option,
      (quiz ?? dailyQuizQuestions)[question].options[option],
    );

Finder _option(String label) =>
    find.byWidgetPredicate((w) => w is AppAnswerOption && w.label == label);

AppAnswerOptionState _stateOf(WidgetTester tester, String label) =>
    tester.widget<AppAnswerOption>(_option(label)).state;

/// The options' states of the [question]-th sample question.
List<AppAnswerOptionState> _states(WidgetTester tester, int question) => [
  for (var i = 0; i < dailyQuizQuestions[question].options.length; i++)
    _stateOf(tester, _label(question, i)),
];

Finder _button(String label) => find.widgetWithText(AppButton, label);

bool _enabled(WidgetTester tester, String label) =>
    tester.widget<AppButton>(_button(label)).onPressed != null;

AppProgressBar _bar(WidgetTester tester) =>
    tester.widget<AppProgressBar>(find.byType(AppProgressBar));

/// The wallet's study points, after any pending reload. Quests pay these,
/// never Talons (D-33).
Future<int> _points(WidgetTester tester) async =>
    (await container(tester).read(walletProvider.future)).studyPoints;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _press(WidgetTester tester, String button) =>
    _tap(tester, _button(button));

/// The answer page's rows, as (title, caption).
List<(String, String?)> _rows(WidgetTester tester) => tester
    .widgetList<AppInfoRow>(find.byType(AppInfoRow))
    .map((r) => (r.title, r.caption))
    .toList();

/// The answer page's card, as (eyebrow, title, body).
(String?, String, String?) _card(WidgetTester tester) {
  final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
  return (card.eyebrow, card.title, card.body);
}

/// Picks [option] of the [question]-th question and checks it.
Future<void> _answer(
  WidgetTester tester,
  int question,
  int option, {
  List<Question>? quiz,
}) async {
  await _tap(tester, _option(_label(question, option, quiz)));
  await _press(tester, 'Check answer');
}

/// Answers the first questions with [picks], moving on after each one, so
/// the next question shows.
Future<void> _playThrough(
  WidgetTester tester,
  List<int> picks, {
  List<Question>? quiz,
}) async {
  for (var i = 0; i < picks.length; i++) {
    await _answer(tester, i, picks[i], quiz: quiz);
    await _press(tester, DailyQuizAnswerPage.continueLabelOf(i + 2));
  }
}

/// Plays the whole sample quiz with one pick per question; the last check
/// records it and opens the last answer page.
Future<void> _playToTheEnd(WidgetTester tester, List<int> picks) async {
  await _playThrough(tester, picks.sublist(0, picks.length - 1));
  await _answer(tester, picks.length - 1, picks.last);
}

/// The quiz opened over Home, as the app does.
Future<void> _openQuiz(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  _Quests? quests,
}) => pumpHome(
  tester,
  config: config,
  size: size,
  location: Routes.dailyQuiz,
  overrides: [
    if (quests != null) questRepositoryProvider.overrideWithValue(quests),
  ],
);

/// The quiz pushed from a plain button, without Home or the router. The
/// test is left to tap "open" so it can pace the loading.
Future<void> _openPlain(WidgetTester tester, List<Override> overrides) async {
  await tester.binding.setSurfaceSize(const Size(428, 926));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      retry: (_, _) => null,
      child: MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const DailyQuizScreen(),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
}

void main() {
  group('the question', () {
    testWidgets('shows the first question as designed', (tester) async {
      await _openQuiz(tester);
      final first = dailyQuizQuestions.first;
      expect(location(tester), Routes.dailyQuiz);
      for (final text in [
        'Daily General Knowledge Quiz',
        'Resets at midnight',
        '+25 study points',
        'Question 1 of 5',
        first.category!,
        first.prompt,
        'Please select the correct answer',
        'A. June 12', // the letters come from the screen
        'B. July 4',
        'C. August 21',
        'D. November 30',
        "About today's quiz",
        DailyQuizInfoCard.body,
        'Check answer',
        DailyQuizFooter.note,
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.byType(DailyQuizAnswerPage), findsNothing);
      expect(_states(tester, 0), everyElement(_idle));
      expect(_enabled(tester, 'Check answer'), isFalse);

      // Five separate 6-tall pills, one filled on the first question.
      final bar = _bar(tester);
      expect(bar.segments, 5);
      expect((bar.segmentGap, bar.height), (6, 6));
      expect(bar.trackColor, AppColors.grey300);
      expect(bar.filledSegments, 1);
    });

    testWidgets('Check answer needs a pick, and the pick can change', (
      tester,
    ) async {
      await _openQuiz(tester);
      expect(_enabled(tester, 'Check answer'), isFalse);

      await _tap(tester, _option(_label(0, 0)));
      expect(_enabled(tester, 'Check answer'), isTrue);
      await _tap(tester, _option(_label(0, 2)));
      expect(_states(tester, 0), [_idle, _idle, _picked, _idle]);
      expect(_enabled(tester, 'Check answer'), isTrue);
    });
  });

  group('the answer page (AH5)', () {
    testWidgets('a right answer opens it: the topic, why, the answer', (
      tester,
    ) async {
      await _openQuiz(tester);
      await _answer(tester, 0, 0);

      expect(location(tester), Routes.dailyQuiz);
      expect(find.byType(DailyQuizAnswerPage), findsOneWidget);
      expect(find.text(DailyQuizAnswerPage.title), findsOneWidget);
      // The question makes way: no options, strip or footer.
      expect(find.byType(DailyQuizQuestionView), findsNothing);
      expect(find.byType(DailyQuizRewardRow), findsNothing);
      expect(find.byType(DailyQuizFooter), findsNothing);
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect((card.icon, card.tone), (AppIcons.trophy, AppStatusTone.talon));
      expect(_card(tester), (
        'QUESTION 1 OF 5',
        'Philippine Independence Day',
        dailyQuizQuestions[0].explanation,
      ));
      expect(_rows(tester), [('Correct answer', 'A. June 12')]);
      expect(_enabled(tester, 'Continue to Question 2'), isTrue);
    });

    testWidgets('questions 2 and 3 read as AH5 and AH7', (tester) async {
      await _openQuiz(tester);
      await _playThrough(tester, [0]);
      await _answer(tester, 1, 0);
      expect(_card(tester), (
        'QUESTION 2 OF 5',
        'Data Privacy Act of 2012',
        'RA 10173 protects personal information and sets rules for how '
            'organizations handle it.',
      ));
      expect(_rows(tester), [
        ('Correct answer', 'A. RA 10173 · Data Privacy Act of 2012'),
      ]);

      await _press(tester, 'Continue to Question 3');
      expect(find.text('Stay safe online'), findsOneWidget); // its category
      await _answer(tester, 2, 0);
      expect(_card(tester), (
        'QUESTION 3 OF 5',
        'Use two-factor authentication',
        'A second verification step can block someone who only knows your '
            'password.',
      ));
      expect(_rows(tester), [
        ('Correct answer', 'A. Turn on two-factor authentication'),
      ]);
      expect(find.text('Continue to Question 4'), findsOneWidget);
    });

    testWidgets('a wrong pick adds the answer given', (tester) async {
      await _openQuiz(tester);
      await _answer(tester, 0, 1);
      expect(_rows(tester), [
        ('Correct answer', 'A. June 12'),
        ('Your answer', 'B. July 4'),
      ]);
    });

    testWidgets('no topic: the category heads it, then a fallback', (
      tester,
    ) async {
      const quiz = [
        Question(
          id: 'a',
          prompt: 'First?',
          category: 'Geography',
          options: ['Yes', 'No'],
          correctIndex: 0,
        ),
        Question(id: 'b', prompt: 'Second?', options: ['Yes'], correctIndex: 0),
      ];
      await _openQuiz(tester, quests: _Quests(quiz: quiz));
      await _answer(tester, 0, 0, quiz: quiz);
      expect(_card(tester), ('QUESTION 1 OF 2', 'Geography', null));
      await _press(tester, 'Continue to Question 2');
      await _answer(tester, 1, 0, quiz: quiz);
      expect(_card(tester).$2, DailyQuizAnswerPage.fallbackHeading);
    });

    testWidgets('Continue moves on; the bar fills a pill a question', (
      tester,
    ) async {
      await _openQuiz(tester);
      for (var i = 0; i < 5; i++) {
        expect(find.text('Question ${i + 1} of 5'), findsOneWidget);
        expect(find.text(dailyQuizQuestions[i].prompt), findsOneWidget);
        // A new question starts clean: nothing picked, the info card back.
        expect(_states(tester, i), everyElement(_idle));
        expect(_enabled(tester, 'Check answer'), isFalse);
        expect(find.text("About today's quiz"), findsOneWidget);
        // The first i + 1 pills are filled Sage-500, the rest Grey-300.
        expect(_bar(tester).filledSegments, i + 1);
        for (var pill = 0; pill < 5; pill++) {
          final box = tester.widget<DecoratedBox>(
            find.byKey(ValueKey('progress-segment-$pill')),
          );
          expect(
            (box.decoration as BoxDecoration).color,
            pill <= i ? AppColors.sage500 : AppColors.grey300,
          );
        }

        await _answer(tester, i, _right[i]);
        expect(_card(tester).$1, 'QUESTION ${i + 1} OF 5');
        if (i < 4) await _press(tester, 'Continue to Question ${i + 2}');
      }
      // The last page goes back to the quests instead of moving on.
      expect(find.text(DailyQuizAnswerPage.doneLabel), findsOneWidget);
      expect(find.textContaining('Continue to'), findsNothing);
    });

    testWidgets('back on an answer page leaves the quiz', (tester) async {
      await _openQuiz(tester);
      await _answer(tester, 0, 0);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
      expect(find.byType(DailyQuizScreen), findsNothing);
    });
  });

  group('finishing (AH7)', () {
    testWidgets('already rewarded today: the last page says so, nothing is '
        'paid', (tester) async {
      await _openQuiz(tester);
      expect(await _points(tester), 300);

      await _playToTheEnd(tester, [0, 1, 0, 2, 0]); // 3 of 5 right
      expect(_rows(tester), [
        ('Correct answer', 'D. Filipino'),
        ('Your answer', 'A. Cebuano'),
        ('Quiz complete · 3 of 5 right', DailyQuizAnswerPage.alreadyEarned),
      ]);
      expect(await _points(tester), 300);
      final quests = await container(tester).read(questsProvider.future);
      expect(
        (quests.first.status, quests.first.done),
        (QuestStatus.claimed, 6),
      );

      await _press(tester, DailyQuizAnswerPage.doneLabel);
      expect(location(tester), Routes.home);
      expect(find.text('24'), findsOneWidget);
    });

    testWidgets('with the reward open: pays it once, whatever the score', (
      tester,
    ) async {
      final quests = _Quests(quests: [_openQuest]);
      await _openQuiz(tester, quests: quests);
      // The open quest has no reset time, so the strip shows only the reward.
      expect(find.text('+25 study points'), findsOneWidget);
      expect(find.text('Resets at midnight'), findsNothing);

      await _playToTheEnd(tester, [1, 1, 1, 0, 0]); // every pick wrong
      expect(_rows(tester).last, (
        'Quiz complete · 0 of 5 right',
        '+25 study points added to your rewards',
      ));
      expect(await _points(tester), 325);
      final quest = (await container(
        tester,
      ).read(questsProvider.future)).single;
      expect((quest.status, quest.done), (QuestStatus.claimed, 6));

      await _press(tester, DailyQuizAnswerPage.doneLabel);
      expect(location(tester), Routes.home);
      // Home's Talon card stays: quests give study points (D-33).
      expect(find.text('24'), findsOneWidget);

      // The same day again: finished, and nothing more is paid.
      unawaited(router(tester).push(Routes.dailyQuiz));
      await tester.pumpAndSettle();
      await _playToTheEnd(tester, _right);
      expect(_rows(tester).last.$2, DailyQuizAnswerPage.alreadyEarned);
      expect(await _points(tester), 325);
      expect((quests.finishCalls, quests.claimCalls), (2, 1));
    });

    testWidgets('Back to quests waits for the save; a failed save shows a '
        'notice and Try again', (tester) async {
      final quests = _Quests(
        quests: [_openQuest],
        failFinishes: 1,
        finishDelay: const Duration(seconds: 1),
      );
      await _openQuiz(tester, quests: quests);
      await _playThrough(tester, _right.sublist(0, 4));
      await _tap(tester, _option(_label(4, _right[4])));
      await tester.tap(_button('Check answer'));
      await tester.pump();

      // Saving: the last page, without a result yet.
      expect(find.byType(DailyQuizAnswerPage), findsOneWidget);
      expect(_enabled(tester, DailyQuizAnswerPage.doneLabel), isFalse);
      expect(_rows(tester), hasLength(1));

      await tester.pump(const Duration(seconds: 2)); // fails
      await tester.pumpAndSettle();
      expect(find.text(DailyQuizAnswerPage.failureTitle), findsOneWidget);
      expect(find.text(DailyQuizAnswerPage.doneLabel), findsNothing);
      expect(_rows(tester), hasLength(1));
      expect(await _points(tester), 300);

      await tester.tap(_button(DailyQuizAnswerPage.retryLabel));
      await tester.pump();
      expect(find.text(DailyQuizAnswerPage.failureTitle), findsNothing);
      expect(_enabled(tester, DailyQuizAnswerPage.doneLabel), isFalse);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(_rows(tester).last.$2, '+25 study points added to your rewards');
      expect((quests.finishCalls, await _points(tester)), (2, 325));
      expect(_enabled(tester, DailyQuizAnswerPage.doneLabel), isTrue);
    });

    testWidgets('leaving while the quiz is saved does not throw, and the '
        'study points still arrive', (tester) async {
      final quests = _Quests(
        quests: [_openQuest],
        finishDelay: const Duration(seconds: 2),
      );
      await _openPlain(tester, [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        questRepositoryProvider.overrideWithValue(quests),
      ]);
      await tester.pumpAndSettle();
      await _playThrough(tester, _right.sublist(0, 4));
      await _tap(tester, _option(_label(4, _right[4])));

      await tester.tap(_button('Check answer'));
      await tester.pump(); // the 2 s save starts
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1)); // route out
      await tester.pump();
      expect(find.byType(DailyQuizScreen), findsNothing);

      await tester.pump(const Duration(seconds: 2)); // the late answer lands
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Claimed and paid together, although nobody was there to see it.
      final scope = ProviderScope.containerOf(
        tester.element(find.text('open')),
      );
      expect(quests.claimCalls, 1);
      expect((await scope.read(walletProvider.future)).studyPoints, 325);
    });
  });

  group('around the question', () {
    testWidgets('back leaves and forgets the progress, a link leads Home', (
      tester,
    ) async {
      await _openQuiz(tester);
      await _playThrough(tester, [0]);
      expect(find.text('Question 2 of 5'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
      expect(find.byType(DailyQuizScreen), findsNothing);

      // Opened again, here by a link: it starts over, and back leads Home.
      router(tester).go(Routes.dailyQuiz);
      await tester.pumpAndSettle();
      expect(find.text('Question 1 of 5'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    testWidgets('the reward strip hides while the quests are unavailable', (
      tester,
    ) async {
      await _openQuiz(tester, quests: _Quests(failQuests: true));
      expect(find.text('Question 1 of 5'), findsOneWidget);
      expect(find.byType(DailyQuizRewardRow), findsNothing);
    });

    testWidgets('loading shows a loader, then the question', (tester) async {
      await _openPlain(tester, [
        fakeConfigProvider.overrideWithValue(
          const FakeConfig(latency: Duration(seconds: 1)),
        ),
      ]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(AppLoader), findsOneWidget);
      expect(find.text('Daily General Knowledge Quiz'), findsOneWidget);
      expect(find.text('Check answer'), findsNothing);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byType(AppLoader), findsNothing);
      expect(find.text('Question 1 of 5'), findsOneWidget);
    });

    testWidgets('empty scenario: no quiz today', (tester) async {
      await _openQuiz(tester, config: emptyConfig);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No quiz today'), findsOneWidget);
      expect(
        find.text('Check back tomorrow for a new set of questions.'),
        findsOneWidget,
      );
      expect(find.text('Check answer'), findsNothing);
      expect(find.byType(DailyQuizRewardRow), findsNothing); // no quests either
      expect(tester.takeException(), isNull);
    });

    testWidgets('error scenario: a retryable error', (tester) async {
      await _openQuiz(tester, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Check answer'), findsNothing);
      expect(find.byType(DailyQuizRewardRow), findsNothing);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('retry loads the quiz again', (tester) async {
      final quests = _Quests(failFetches: 1);
      await _openQuiz(tester, quests: quests);
      expect(find.byType(ErrorState), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(quests.fetchCalls, 2);
      expect(find.byType(ErrorState), findsNothing);
      expect(find.text('Question 1 of 5'), findsOneWidget);
    });
  });

  group('narrow screens', () {
    // Long text (the right option is B) at two widths, and the sample quiz.
    for (final (size, quiz) in [
      (const Size(360, 640), _longQuiz),
      (const Size(320, 568), _longQuiz),
      (const Size(360, 800), null),
    ]) {
      testWidgets('no overflow at ${size.width.round()} dp, '
          '${quiz == null ? 'sample' : 'long'} text', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final quests = _Quests(
          quests: [_openQuest],
          quiz: quiz,
          failFinishes: 1,
        );
        await _openQuiz(tester, size: size, quests: quests);
        expect(tester.takeException(), isNull);

        // Picks A, B, A, ...: right and wrong answer pages.
        final count = (quiz ?? dailyQuizQuestions).length;
        for (var i = 0; i < count; i++) {
          await _answer(tester, i, i.isEven ? 0 : 1, quiz: quiz);
          expect(tester.takeException(), isNull);
          if (i < count - 1) {
            await _press(tester, 'Continue to Question ${i + 2}');
          }
        }

        // The last page with the failed-save notice, then with the result.
        expect(find.text(DailyQuizAnswerPage.failureTitle), findsOneWidget);
        await _press(tester, DailyQuizAnswerPage.retryLabel);
        expect(find.textContaining('Quiz complete'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the next question starts at the top', (tester) async {
      await _openQuiz(
        tester,
        size: const Size(360, 640),
        quests: _Quests(quiz: _longQuiz),
      );
      ScrollPosition position() =>
          tester.state<ScrollableState>(find.byType(Scrollable).first).position;

      // Picking the last option scrolls the question down.
      await _tap(tester, _option(_label(0, 3, _longQuiz)));
      expect(position().pixels, greaterThan(0));
      await _press(tester, 'Check answer');
      await _press(tester, 'Continue to Question 2');
      expect(position().pixels, 0);
    });
  });

  group('the design', () {
    testWidgets('lays out like frame 15 at 428 dp', (tester) async {
      await _openQuiz(tester);
      Rect rect(Finder finder) => tester.getRect(finder);

      // Reward strip: 48 tall under the 48 bar, 16 in from each side.
      final strip = rect(find.byType(DailyQuizRewardRow));
      expect((strip.top, strip.height), (48, 48));
      expect(rect(find.text('Resets at midnight')).left, 16);
      expect(rect(find.text('+25 study points')).right, 428 - 16);

      // Counter: 64 tall; the bar from 28 to 400, five 6-tall pills 6 apart.
      expect(rect(find.byType(DailyQuizCounter)).height, 64);
      final bar = rect(find.byType(AppProgressBar));
      expect((bar.left, bar.right, bar.height), (28, 400, 6));
      final pills = [
        for (var i = 0; i < 5; i++)
          rect(find.byKey(ValueKey('progress-segment-$i'))),
      ];
      for (var i = 0; i < 5; i++) {
        expect(pills[i].height, 6);
        expect(pills[i].width, closeTo((372 - 4 * 6) / 5, 1e-6));
        if (i > 0) expect(pills[i].left - pills[i - 1].right, 6);
      }

      // The question and the hint start 24 in; the options 28, 16 apart.
      expect(rect(find.text(dailyQuizQuestions.first.prompt)).left, 24);
      expect(rect(find.text('Please select the correct answer')).left, 24);
      final a = rect(_option(_label(0, 0)));
      final b = rect(_option(_label(0, 1)));
      final d = rect(_option(_label(0, 3)));
      expect((a.left, a.right), (28, 400));
      expect(b.top - a.bottom, 16);

      // The info card: 24 under the options, 16 inside.
      final info = rect(find.byType(DailyQuizInfoCard));
      expect((info.left, info.right), (28, 400));
      expect(info.top - d.bottom, 24);
      expect(rect(find.text("About today's quiz")).top, info.top + 16);
      expect(rect(find.text(DailyQuizInfoCard.body)).left, info.left + 16);

      // The button: large, 24 from each edge; the note centred 8 under it.
      final button = rect(_button('Check answer'));
      expect((button.left, button.right, button.height), (24, 404, 48));
      final note = rect(find.text(DailyQuizFooter.note));
      expect(note.center.dx, 214);
      expect(note.top - button.bottom, 8);
      expect(note.bottom, 926 - 24);
    });

    testWidgets('uses the spec text styles and colours', (tester) async {
      await _openQuiz(tester);
      void expectStyle(String text, TextStyle base, Color color) {
        final style = tester.widget<Text>(find.text(text)).style!;
        expect(style.fontSize, base.fontSize, reason: text);
        expect(style.fontWeight, base.fontWeight, reason: text);
        expect(style.height, base.height, reason: text);
        expect(style.fontFamily, base.fontFamily, reason: text);
        expect(style.color, color, reason: text);
      }

      final first = dailyQuizQuestions.first;
      expectStyle('Resets at midnight', AppTypography.c1, AppColors.grey500);
      // The one Bold override of the frame.
      expectStyle('+25 study points', AppTypography.c1Bold, AppColors.sky900);
      expectStyle('Question 1 of 5', AppTypography.c1, AppColors.grey500);
      expectStyle(first.category!, AppTypography.c1, AppColors.sage500);
      expectStyle(first.prompt, AppTypography.s1, AppColors.grey900);
      expectStyle(
        'Please select the correct answer',
        AppTypography.b3,
        AppColors.grey500,
      );
      expectStyle("About today's quiz", AppTypography.c1, AppColors.sage500);
      expectStyle(DailyQuizInfoCard.body, AppTypography.c3, AppColors.sage500);
      expectStyle(DailyQuizFooter.note, AppTypography.c1, AppColors.grey500);

      // The info card is Sage-100 with a 16 radius.
      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(DailyQuizInfoCard),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.sage100);
      expect(decoration.borderRadius, BorderRadius.circular(16));
    });

    testWidgets('semantics: the counter once', (tester) async {
      final handle = tester.ensureSemantics();
      await _openQuiz(tester);
      expect(find.bySemanticsLabel('Question 1 of 5'), findsOneWidget);
      handle.dispose();
    });
  });

  group('DailyQuizController', () {
    ProviderContainer makeContainer({
      FakeConfig config = FakeConfig.instant,
      _Quests? quests,
      _FlakyWallet? wallet,
    }) {
      final container = ProviderContainer(
        overrides: [
          fakeConfigProvider.overrideWithValue(config),
          if (quests != null) questRepositoryProvider.overrideWithValue(quests),
          if (wallet != null)
            walletRepositoryProvider.overrideWithValue(wallet),
        ],
        retry: (_, _) => null,
      );
      addTearDown(container.dispose);
      // Auto-disposed: a listener keeps it alive between calls.
      final subscription = container.listen(
        dailyQuizControllerProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      return container;
    }

    DailyQuizState stateOf(ProviderContainer container) =>
        container.read(dailyQuizControllerProvider).requireValue;

    /// Plays the sample quiz with [picks]; stops after the last check.
    Future<DailyQuizController> playAll(
      ProviderContainer container,
      List<int> picks,
    ) async {
      await container.read(dailyQuizControllerProvider.future);
      final controller = container.read(dailyQuizControllerProvider.notifier);
      for (var i = 0; i < picks.length; i++) {
        controller
          ..select(picks[i])
          ..check();
        if (i < picks.length - 1) controller.next();
      }
      return controller;
    }

    test('select, check and next only work in order', () async {
      final container = makeContainer();
      final start = await container.read(dailyQuizControllerProvider.future);
      expect(start.questions, hasLength(5));
      expect((start.index, start.selected, start.checked), (0, null, false));
      final controller = container.read(dailyQuizControllerProvider.notifier);

      // Out of order or out of range: ignored.
      controller
        ..check()
        ..next()
        ..select(-1)
        ..select(4);
      expect(stateOf(container).selected, isNull);
      controller
        ..select(2)
        ..next();
      expect((stateOf(container).selected, stateOf(container).index), (2, 0));

      // Checked: locked, and a second check counts nothing.
      controller
        ..check() // wrong
        ..select(0)
        ..check();
      expect(stateOf(container).selected, 2);
      expect(stateOf(container).correctCount, 0);
      controller.next();
      expect(
        (stateOf(container).index, stateOf(container).selected),
        (1, null),
      );

      controller
        ..select(0) // right
        ..check()
        ..check();
      expect(stateOf(container).correctCount, 1);
    });

    test('finish pays the reward once and reports the score', () async {
      final quests = _Quests(quests: [_openQuest]);
      final container = makeContainer(quests: quests);
      await container.read(dailyQuizControllerProvider.future);
      final controller = container.read(dailyQuizControllerProvider.notifier);
      expect(await controller.finish(), isNull); // nothing answered yet
      controller
        ..select(0) // right
        ..check();
      expect(await controller.finish(), isNull); // not the last question
      expect(quests.finishCalls, 0);

      controller.next();
      await playAll(container, [1, 0, 2, 0]); // wrong, right, right, wrong
      final result = (await controller.finish())!;
      expect(
        (result.correct, result.total, result.studyPointsEarned),
        (3, 5, 25),
      );
      expect(stateOf(container).result, same(result));
      expect((await container.read(walletProvider.future)).studyPoints, 325);
      expect((await quests.fetchQuests()).single.status, QuestStatus.claimed);
      expect(await controller.finish(), isNull); // finished

      // A fresh run the same day: nothing more is paid.
      container.invalidate(dailyQuizControllerProvider);
      final again = (await (await playAll(container, _right)).finish())!;
      expect((again.correct, again.studyPointsEarned), (5, 0));
      expect((await container.read(walletProvider.future)).studyPoints, 325);
      expect(quests.claimCalls, 1);
    });

    test('a quest completed earlier but never claimed is paid now', () async {
      final quests = _Quests(
        quests: [_openQuest.copyWith(status: QuestStatus.completed)],
      );
      final container = makeContainer(quests: quests);
      final result = (await (await playAll(container, _right)).finish())!;
      expect(result.studyPointsEarned, 25);
      expect((await container.read(walletProvider.future)).studyPoints, 325);
    });

    test(
      'a failed finish can be retried; unpaid study points are paid next',
      () async {
        final quests = _Quests(quests: [_openQuest], failFinishes: 1);
        final wallet = _FlakyWallet();
        final container = makeContainer(quests: quests, wallet: wallet);
        final controller = await playAll(container, _right);
        final history = (await wallet.fetchTalonHistory()).length;

        // 1: recording fails. 2: the quest is claimed, adding the points fails.
        expect(await controller.finish(), isNull);
        final failed = stateOf(container);
        expect(
          (failed.finishFailed, failed.finishing, failed.canFinish),
          (true, false, true),
        );
        expect(await controller.finish(), isNull);
        expect((await quests.fetchQuests()).single.status, QuestStatus.claimed);
        expect((await wallet.fetchWallet()).studyPoints, 300);

        // 3: asking the quest again would say "claimed" and pay nothing, so the
        // owed study points are paid instead.
        final result = (await controller.finish())!;
        expect(result.studyPointsEarned, 25);
        expect((await wallet.fetchWallet()).studyPoints, 325);
        // No Talons: the balance and its history stay as they were (D-33).
        expect((await wallet.fetchWallet()).talons, 24);
        expect(await wallet.fetchTalonHistory(), hasLength(history));
        expect(
          (quests.finishCalls, quests.claimCalls, wallet.earnCalls),
          (2, 1, 2),
        );
        expect(stateOf(container).finishFailed, isFalse);
      },
    );

    test('a finish already running ignores a second call', () async {
      final quests = _Quests(
        quests: [_openQuest],
        finishDelay: const Duration(milliseconds: 20),
      );
      final container = makeContainer(quests: quests);
      final controller = await playAll(container, _right);

      final first = controller.finish();
      expect(stateOf(container).finishing, isTrue);
      expect(await controller.finish(), isNull);
      expect((await first)!.studyPointsEarned, 25);
      expect((quests.finishCalls, quests.claimCalls), (1, 1));
    });

    test(
      'no quiz, or one that failed to load, leaves nothing to play',
      () async {
        final empty = makeContainer(config: emptyConfig);
        final none = await empty.read(dailyQuizControllerProvider.future);
        expect((none.hasQuestions, none.canSelect), (false, false));
        final controller = empty.read(dailyQuizControllerProvider.notifier);
        controller
          ..select(0)
          ..check()
          ..next();
        expect(await controller.finish(), isNull);

        final failed = makeContainer(quests: _Quests(failFetches: 1));
        await expectLater(
          failed.read(dailyQuizControllerProvider.future),
          throwsA(isA<RepositoryException>()),
        );
        failed.read(dailyQuizControllerProvider.notifier)
          ..select(0)
          ..check()
          ..next();
        failed.invalidate(dailyQuizControllerProvider);
        final loaded = await failed.read(dailyQuizControllerProvider.future);
        expect(loaded.questions, hasLength(5));
      },
    );
  });
}
