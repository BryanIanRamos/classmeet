import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/display/celebration_hero.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/create/application/quiz_generation_controller.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_ready_screen.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_source_screen.dart';
import 'package:classmeet/features/play/application/generated_quiz_starter.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:classmeet/features/study/presentation/screens/your_quizzes_screen.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'create_wizard_helpers.dart';

const _quiz = Quiz(
  id: 'new',
  title: 'Week 2: Number Systems Quiz',
  classCode: 'ITE13',
  questionCount: 10,
  difficulty: Difficulty.mixed,
  isAiGenerated: true,
);

final List<Override> _made = [
  createdQuizProvider('new').overrideWith((ref) async => _quiz),
];

void main() {
  group('QuizReadyScreen (118)', () {
    testWidgets('shows the quiz in three facts', (tester) async {
      await pumpWizard(tester, Routes.quizReady('new'), overrides: _made);
      expect(find.byType(CelebrationHero), findsOneWidget);
      expect(find.text('Quiz setup complete!'), findsOneWidget);
      expect(
        find.text('Your 10-question mixed quiz is ready to practice.'),
        findsOneWidget,
      );
      expect(find.text('10 Questions'), findsOneWidget);
      expect(find.text('Mixed difficulty'), findsOneWidget);
      expect(find.text('AI-Generated'), findsOneWidget);
    });

    testWidgets('a quiz made by hand is not called AI-generated', (
      tester,
    ) async {
      await pumpWizard(
        tester,
        Routes.quizReady('new'),
        overrides: [
          createdQuizProvider(
            'new',
          ).overrideWith((ref) async => _quiz.copyWith(isAiGenerated: false)),
        ],
      );
      expect(find.text('AI-Generated'), findsNothing);
      expect(find.text('10 Questions'), findsOneWidget);
    });

    testWidgets('Take quiz now: a generated run over Your quizzes (QS1)', (
      tester,
    ) async {
      await pumpWizard(tester, Routes.quizReady('number-systems'));
      await tester.tap(find.text('Take quiz now'));
      await tester.pumpAndSettle();
      expect(location(tester), startsWith('/play/run/'));
      expect(find.text('Question 1 of 10'), findsOneWidget);
      expect(find.text('AI-generated'), findsOneWidget);
      expect(find.text(QuestionScreen.tapLabel), findsOneWidget);
      final attemptId = location(tester).split('/').last;
      final attempt = await container(
        tester,
      ).read(attemptRepositoryProvider).fetchAttempt(attemptId);
      expect(attempt.kind, AttemptKind.generated);
      expect(attempt.quizId, 'number-systems');

      // "Exit quiz" lands on CS5, then Study.
      router(tester).pop();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.studyQuizzes);
      expect(find.byType(YourQuizzesScreen), findsOneWidget);
      router(tester).pop();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.study);
    });

    testWidgets('Take quiz now: a failed start says so and stays', (
      tester,
    ) async {
      // The overridden quiz "new" is unknown to the attempt fake.
      await pumpWizard(tester, Routes.quizReady('new'), overrides: _made);
      await tester.tap(find.text('Take quiz now'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizReady('new'));
      expect(
        find.widgetWithText(AppAlert, GeneratedQuizStarter.failureTitle),
        findsOneWidget,
      );
      expect(find.text('Take quiz now'), findsOneWidget);
    });

    testWidgets('Create another quiz: a fresh wizard on top of Study', (
      tester,
    ) async {
      await pumpWizard(tester, Routes.quizPreview, overrides: _made);
      draftController(tester).setQuestionCount(20);
      router(tester).push(Routes.quizReady('new')).ignore();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create another quiz'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizSource);
      expect(find.byType(QuizSourceScreen), findsOneWidget);
      expect(draftOf(tester).setup.questionCount, 10);
      router(tester).pop();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.study);
    });

    testWidgets('back goes to Study, not into the wizard', (tester) async {
      await pumpWizard(tester, Routes.quizPreview, overrides: _made);
      router(tester).push(Routes.quizReady('new')).ignore();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.study);
      expect(find.byType(QuizReadyScreen), findsNothing);
    });

    testWidgets('an unknown quiz shows an error state', (tester) async {
      await pumpWizard(tester, Routes.quizReady('nope'));
      expect(find.byType(ErrorState), findsOneWidget);
    });

    for (final size in wizardSizes) {
      testWidgets('no overflow at $size', (tester) async {
        await pumpWizard(
          tester,
          Routes.quizReady('new'),
          size: size,
          overrides: _made,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
