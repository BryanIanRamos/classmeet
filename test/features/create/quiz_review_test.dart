import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_create_repository.dart';
import 'package:classmeet/data/fakes/fake_quiz_repository.dart';
import 'package:classmeet/data/fakes/fake_wallet_repository.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/create/application/quiz_review_controller.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_customize_screen.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_preview_screen.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_ready_screen.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_review_screen.dart';
import 'package:classmeet/features/create/presentation/widgets/generated_question_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import 'create_wizard_helpers.dart';

/// The fake create repository, except that dropping a quiz fails.
class _StickyQuizzes extends FakeCreateRepository {
  _StickyQuizzes(FakeQuizRepository quizzes)
    : super(
        FakeConfig.instant,
        quizzes: quizzes,
        wallet: FakeWalletRepository(FakeConfig.instant),
      );

  var discards = 0;

  @override
  Future<void> discardQuiz(String quizId) async {
    discards++;
    throw const RepositoryException('offline');
  }
}

AppButton _button(WidgetTester tester, String label) => tester.widget(
  find.byWidgetPredicate((w) => w is AppButton && w.label == label),
);

/// Steps 2 and 3 of the wizard, then Continue: the instant fakes make the
/// quiz at once, and 117 moves on to PP5.
Future<void> _generate(
  WidgetTester tester, {
  Size size = const Size(428, 926),
  List<Override> overrides = const [],
}) async {
  await pumpWizard(
    tester,
    Routes.quizCustomize,
    size: size,
    overrides: overrides,
  );
  router(tester).push(Routes.quizPreview).ignore();
  await tester.pumpAndSettle();
  await tester.tap(find.text('Continue'));
  await tester.pumpAndSettle();
}

Future<List<Quiz>> _myQuizzes(WidgetTester tester) =>
    container(tester).read(quizRepositoryProvider).fetchQuizzes();

void main() {
  setUpAll(loadAppFonts);

  group('PP5 Review questions', () {
    testWidgets('117 opens it with the new quiz: the count and the cards', (
      tester,
    ) async {
      await _generate(tester);
      expect(location(tester), Routes.quizReview('generated-1'));
      expect(find.text('Review questions'), findsOneWidget);
      expect(find.text('10 questions'), findsOneWidget);
      final first = tester.widget<GeneratedQuestionCard>(
        find.byType(GeneratedQuestionCard).first,
      );
      expect(
        first.question.prompt,
        'Which part of the computer carries out instructions from programs?',
      );
      expect(find.text('Multiple choice'), findsWidgets);
      expect(find.text('Source: Week 1 · Computer Basics'), findsWidgets);
      expect(_button(tester, 'Save quiz').onPressed, isNotNull);
      expect(_button(tester, 'Regenerate').onPressed, isNotNull);
    });

    testWidgets('geometry at 428', (tester) async {
      await _generate(tester);
      final count = tester.getRect(find.text('10 questions'));
      expect(count.topLeft, const Offset(20, 48 + 16));
      final card = tester.getRect(find.byType(GeneratedQuestionCard).first);
      expect(card.top, count.bottom + 12);
      expect((card.left, card.width), (20, 388));
      final second = tester.getRect(find.byType(GeneratedQuestionCard).at(1));
      expect(second.top, card.bottom + 12);

      final regenerate = tester.getRect(
        find.byWidgetPredicate(
          (w) => w is AppButton && w.label == 'Regenerate',
        ),
      );
      final save = tester.getRect(
        find.byWidgetPredicate((w) => w is AppButton && w.label == 'Save quiz'),
      );
      expect(regenerate.top, save.top);
      expect(save.left - regenerate.right, 12);
      expect((regenerate.left, save.right), (20, 408));
      expect(regenerate.height, 48);
    });

    testWidgets('a card: the format chip, the prompt and the source', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GeneratedQuestionCard(
              question: Question(
                id: 'q',
                prompt: 'RAM keeps data after the computer is turned off.',
                type: QuestionType.trueOrFalse,
                correctIndex: 1,
                sourceLabel: 'Week 1 · Computer Basics',
              ),
            ),
          ),
        ),
      );
      expect(find.text('True or false'), findsOneWidget);
      expect(
        find.text('RAM keeps data after the computer is turned off.'),
        findsOneWidget,
      );
      expect(find.text('Source: Week 1 · Computer Basics'), findsOneWidget);
      expect(
        GeneratedQuestionCard.sourceOf(
          const Question(id: 'q', prompt: 'p', correctIndex: 0),
        ),
        isNull,
      );
    });

    testWidgets('Save quiz opens Quiz setup complete in its place', (
      tester,
    ) async {
      await _generate(tester);
      await tester.tap(find.text('Save quiz'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizReady('generated-1'));
      expect(find.byType(QuizReadyScreen), findsOneWidget);
      expect((await _myQuizzes(tester)).first.id, 'generated-1');
    });

    testWidgets('Regenerate drops the quiz and returns to step 2', (
      tester,
    ) async {
      await _generate(tester);
      await tester.tap(find.text('Regenerate'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizCustomize);
      expect(find.byType(QuizCustomizeScreen), findsOneWidget);
      expect(
        (await _myQuizzes(tester)).map((q) => q.id),
        isNot(contains('generated-1')),
      );
    });

    testWidgets('a failed Regenerate says so and keeps the page', (
      tester,
    ) async {
      final quizzes = FakeQuizRepository(FakeConfig.instant);
      final create = _StickyQuizzes(quizzes);
      await _generate(
        tester,
        overrides: [
          quizRepositoryProvider.overrideWithValue(quizzes),
          createRepositoryProvider.overrideWithValue(create),
        ],
      );
      await tester.tap(find.text('Regenerate'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizReview('generated-1'));
      expect(find.byType(AppAlert), findsOneWidget);
      expect(find.text(QuizReviewScreen.discardFailedTitle), findsOneWidget);
      await tester.tap(find.text('Regenerate'));
      await tester.pumpAndSettle();
      expect(create.discards, 2);
    });

    testWidgets('Back returns to the preview and keeps the quiz', (
      tester,
    ) async {
      await _generate(tester);
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizPreview);
      expect(find.byType(QuizPreviewScreen), findsOneWidget);
      expect((await _myQuizzes(tester)).first.id, 'generated-1');
    });

    testWidgets('a quiz without questions says so', (tester) async {
      await pumpWizard(
        tester,
        Routes.quizReview('intro-computing'),
        overrides: [
          quizReviewProvider.overrideWith(
            (ref, id) async => (
              quiz: const Quiz(
                id: 'intro-computing',
                title: 'Quiz',
                classCode: '',
                questionCount: 0,
                difficulty: Difficulty.mixed,
              ),
              questions: const <Question>[],
            ),
          ),
        ],
      );
      expect(find.text('0 questions'), findsOneWidget);
      expect(find.byType(EmptyState), findsOneWidget);
    });

    testWidgets('a failed load retries; the buttons wait for it', (
      tester,
    ) async {
      await pumpWizard(
        tester,
        Routes.quizReview('intro-computing'),
        config: errorConfig,
      );
      expect(find.byType(ErrorState), findsOneWidget);
      expect(_button(tester, 'Save quiz').onPressed, isNull);
      expect(_button(tester, 'Regenerate').onPressed, isNull);
    });
  });

  group('sizes', () {
    for (final size in const [Size(360, 640), Size(320, 568)]) {
      testWidgets('PP5 fits ${size.width.round()} wide, large text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _generate(tester, size: size);
        expect(find.byType(QuizReviewScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
