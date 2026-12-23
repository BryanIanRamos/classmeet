import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_quest_repository.dart';
import 'package:classmeet/data/fakes/samples/quest_samples.dart';
import 'package:classmeet/data/models/quest.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/home/presentation/screens/daily_quiz_screen.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// Today's quest with the reward still to earn (the sample one is claimed).
const _openQuest = Quest(
  id: dailyQuizQuestId,
  title: 'Daily General Knowledge Quiz',
  kind: QuestKind.daily,
  rewardStudyPoints: 5,
  done: 5,
  total: 7,
);

final List<Override> _instant = [
  fakeConfigProvider.overrideWithValue(FakeConfig.instant),
];

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Question 1 of the sample quiz: the right answer, checked, then on to
/// question 2, the design's.
Future<void> _toQuestionTwo(WidgetTester tester) async {
  await _tap(tester, find.text('A. June 12'));
  await _tap(tester, find.text('Check answer'));
  await _tap(tester, find.text('Continue to Question 2'));
}

void main() {
  testWidgets('15 daily gk quiz', (tester) async {
    // The design shows question 2 of 5 with "A." picked. The sample quiz keeps
    // that question second, so the render plays through question 1 first.
    await renderScreen(
      tester,
      'home/15_daily_gk_quiz',
      const DailyQuizScreen(),
      overrides: _instant,
      fullPage: true,
      prepare: (tester) async {
        await _toQuestionTwo(tester);
        await _tap(tester, find.text('A. RA 10173 · Data Privacy Act of 2012'));
      },
    );
  });

  // AH5 and AH7: the answer pages of questions 2 and 3 (right picks). AH6
  // draws question 3 as answer cards; the app keeps 15's radios + Check
  // (INC-46), so that render differs on purpose.
  testWidgets('AH5 answer page, question 2', (tester) async {
    await renderScreen(
      tester,
      'account-home/AH5_daily_knowledge_quiz_data_privacy_act_of_2012',
      const DailyQuizScreen(),
      overrides: _instant,
      prepare: (tester) async {
        await _toQuestionTwo(tester);
        await _tap(tester, find.text('A. RA 10173 · Data Privacy Act of 2012'));
        await _tap(tester, find.text('Check answer'));
      },
    );
  });

  testWidgets('AH6 question 3', (tester) async {
    await renderScreen(
      tester,
      'account-home/AH6_daily_knowledge_quiz_stay_safe_online',
      const DailyQuizScreen(),
      overrides: _instant,
      prepare: (tester) async {
        await _toQuestionTwo(tester);
        await _tap(tester, find.text('A. RA 10173 · Data Privacy Act of 2012'));
        await _tap(tester, find.text('Check answer'));
        await _tap(tester, find.text('Continue to Question 3'));
      },
    );
  });

  testWidgets('AH7 answer page, question 3', (tester) async {
    await renderScreen(
      tester,
      'account-home/AH7_daily_knowledge_quiz_use_two_factor_authentication',
      const DailyQuizScreen(),
      overrides: _instant,
      prepare: (tester) async {
        await _toQuestionTwo(tester);
        await _tap(tester, find.text('A. RA 10173 · Data Privacy Act of 2012'));
        await _tap(tester, find.text('Check answer'));
        await _tap(tester, find.text('Continue to Question 3'));
        await _tap(tester, find.text('A. Turn on two-factor authentication'));
        await _tap(tester, find.text('Check answer'));
      },
    );
  });

  // The last answer page with the recorded quiz (provisional rows, GAP-49):
  // a wrong last pick, talons earned or already taken. No reference image.
  for (final (name, earns) in [
    ('home/15_daily_gk_quiz_last_earned', true),
    ('home/15_daily_gk_quiz_last_already', false),
  ]) {
    testWidgets('15 daily gk quiz, last answer page ($earns)', (tester) async {
      await renderScreen(
        tester,
        name,
        const DailyQuizScreen(),
        overrides: [
          ..._instant,
          // A fresh fake per size, so each run earns the talons.
          if (earns)
            questRepositoryProvider.overrideWith(
              (_) =>
                  FakeQuestRepository(FakeConfig.instant, quests: [_openQuest]),
            ),
        ],
        prepare: (tester) async {
          const picks = [0, 1, 0, 2, 0];
          for (var i = 0; i < picks.length; i++) {
            final options = dailyQuizQuestions[i].options;
            final letter = String.fromCharCode(0x41 + picks[i]);
            await _tap(tester, find.text('$letter. ${options[picks[i]]}'));
            await _tap(tester, find.text('Check answer'));
            if (i < picks.length - 1) {
              await _tap(tester, find.text('Continue to Question ${i + 2}'));
            }
          }
        },
      );
    });
  }
}
