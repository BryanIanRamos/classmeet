import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/mistake_samples.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/mistake.dart';
import 'package:classmeet/features/play/application/mistake_practice_starter.dart';
import 'package:classmeet/features/play/presentation/screens/mistake_bank_screen.dart';
import 'package:classmeet/features/play/presentation/screens/mistake_question_screen.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import 'mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// A missed question of the Mistake Bank (GAP-32).

const _ram = '$sampleQuizId-q3';
const _noAnswer = 'mistake-ite13-functions';

Future<void> _open(
  WidgetTester tester,
  String questionId, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
}) async {
  useSize(tester, size);
  await pumpHome(
    tester,
    config: config,
    size: size,
    location: Routes.mistakeQuestion(questionId),
  );
}

Future<void> _show(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);

void main() {
  test('copy', () {
    const entry = MistakeEntry(
      questionId: 'q',
      prompt: 'p',
      classCode: 'ITE13',
      correctStreak: 1,
    );
    expect(
      MistakeQuestionScreen.masteryOf(entry),
      '1 of 2 right in a row to master it',
    );
    expect(
      MistakeQuestionScreen.masteryOf(entry.copyWith(correctStreak: 2)),
      'Mastered: 2 right in a row',
    );
    expect(
      MistakeQuestionScreen.practiceLabelOf('ITE13'),
      'Practice ITE13 mistakes',
    );
  });

  testWidgets('shows the question, its choices and the right one', (
    tester,
  ) async {
    await _open(tester, _ram);
    final question = sampleMistakeQuestions[_ram]!;
    expect(find.text(MistakeQuestionScreen.title), findsWidgets);
    expect(find.text('ITE13 · MISSED 3 TIMES'), findsOneWidget);
    expect(find.text(question.prompt), findsOneWidget);
    for (final option in question.options) {
      await _show(tester, find.text(option));
    }
    expect(find.bySemanticsLabel(RegExp('Right answer')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(
          MistakeQuestionScreen.optionKeyOf(question.correctIndex),
        ),
        matching: find.text('Random Access Memory'),
      ),
      findsOneWidget,
    );
    await _show(tester, find.text(question.explanation!));
    expect(find.text(MistakeQuestionScreen.whyTitle), findsOneWidget);
  });

  testWidgets('a question kept without its answer says so', (tester) async {
    await _open(tester, _noAnswer);
    expect(find.text('List four functions of a computer'), findsOneWidget);
    await _show(tester, find.text(MistakeQuestionScreen.noAnswerTitle));
    expect(find.text(MistakeQuestionScreen.answerTitle), findsNothing);
  });

  testWidgets('practice starts on the class and opens the run', (tester) async {
    await _open(tester, _ram);
    await tester.tap(find.text(MistakeQuestionScreen.practiceLabelOf('ITE13')));
    await tester.pumpAndSettle();
    expect(find.byType(QuestionScreen), findsOneWidget);
  });

  testWidgets('a question the bank does not have shows the error', (
    tester,
  ) async {
    await _open(tester, 'nope');
    expect(find.byType(ErrorState), findsOneWidget);
  });

  testWidgets('a failed load shows the error', (tester) async {
    await _open(
      tester,
      _ram,
      config: const FakeConfig(
        scenario: FakeScenario.error,
        latency: Duration.zero,
      ),
    );
    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.text(MistakePracticeStarter.failureTitle), findsNothing);
  });

  testWidgets('back goes to the bank under it', (tester) async {
    await pumpHome(tester, location: Routes.mistakeBank);
    await tester.tap(find.text('What does RAM stand for?'));
    await tester.pumpAndSettle();
    expect(find.byType(MistakeQuestionScreen), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(MistakeBankScreen), findsOneWidget);
  });

  testWidgets('fits 360 with text ×1.3', (tester) async {
    setTextScale(tester, 1.3);
    await _open(tester, _ram, size: const Size(360, 640));
    await _show(tester, find.text(sampleMistakeQuestions[_ram]!.sourceLabel!));
    expect(tester.takeException(), isNull);
  });
}
