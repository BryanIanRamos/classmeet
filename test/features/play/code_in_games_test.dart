import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/display/app_code_block.dart';
import 'package:classmeet/data/fakes/fake_mistake_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/home/presentation/widgets/daily_quiz_question_view.dart';
import 'package:classmeet/features/play/presentation/widgets/question_code.dart';
import 'package:classmeet/features/play/presentation/widgets/streak_run_parts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';

/// Code questions (D-50) on the screens with their own question layout:
/// Streak Run and Streak Race's card, the daily quiz and a missed question.
/// Boss Fight, Semester Rush and the question screen: question_code_test.

final _q = sampleProgrammingBasicsQuestions.first;

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(
      body: SingleChildScrollView(
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: 328, child: child),
        ),
      ),
    ),
  ),
);

void main() {
  setUpAll(loadAppFonts);

  group('StreakQuestionCard', () {
    testWidgets('shows the code compact under the question', (tester) async {
      await _pump(tester, StreakQuestionCard(prompt: _q.prompt, question: _q));
      final code = tester.widget<AppCodeBlock>(
        find.byKey(QuestionCode.blockKey),
      );
      expect(code.size, AppCodeBlockSize.compact);
      expect(
        tester.getTopLeft(find.byKey(QuestionCode.blockKey)).dy,
        greaterThan(tester.getBottomLeft(find.text(_q.prompt)).dy),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('without a question, only the prompt', (tester) async {
      await _pump(tester, StreakQuestionCard(prompt: _q.prompt));
      expect(find.byType(AppCodeBlock), findsNothing);
    });
  });

  testWidgets('the daily quiz shows a question’s code under it', (
    tester,
  ) async {
    await _pump(
      tester,
      DailyQuizQuestionView(
        question: _q,
        number: 1,
        total: 3,
        selected: null,
        onSelect: (_) {},
      ),
    );
    expect(find.byType(AppCodeBlock), findsOneWidget);
    expect(find.text('Python'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a missed code question shows its code', (tester) async {
    await pumpHome(tester, size: const Size(360, 800));
    (container(tester).read(mistakeRepositoryProvider) as FakeMistakeRepository)
        .recordMiss(
          questionId: _q.id,
          prompt: _q.prompt,
          classCode: 'ITE13',
          question: _q,
        );
    router(tester).go(Routes.mistakeQuestion(_q.id));
    await tester.pumpAndSettle();
    expect(find.byKey(QuestionCode.blockKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
