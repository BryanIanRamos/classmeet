import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/display/app_code_block.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/features/play/application/boss_fight_round.dart';
import 'package:classmeet/features/play/application/quiz_formats.dart';
import 'package:classmeet/features/play/presentation/widgets/question_code.dart';
import 'package:classmeet/features/play/presentation/widgets/question_prompt.dart';
import 'package:classmeet/features/play/presentation/widgets/round_prompt.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import 'question_test_helpers.dart';

/// Code in quiz questions (D-50): the question screen, Boss Fight and
/// Semester Rush prompts, and the Standard formats keep it.

Future<void> _pump(WidgetTester tester, Widget child, {double width = 396}) =>
    tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: width, child: child),
            ),
          ),
        ),
      ),
    );

final _q1 = sampleProgrammingBasicsQuestions.first;

void main() {
  setUpAll(loadAppFonts);

  test('every sample code question has code and a known language', () {
    expect(sampleProgrammingBasicsQuestions, hasLength(8));
    for (final q in sampleProgrammingBasicsQuestions) {
      expect(QuestionCode.has(q), isTrue, reason: q.id);
      expect(
        ['python', 'javascript', 'java', 'c', 'cpp'],
        contains(q.codeLanguage),
        reason: q.id,
      );
      expect(q.correctIndex, lessThan(q.options.length), reason: q.id);
    }
  });

  group('QuestionPrompt', () {
    testWidgets('shows the code under the question, 12 below', (tester) async {
      await _pump(tester, QuestionPrompt(prompt: _q1.prompt, question: _q1));
      final block = find.byKey(QuestionCode.blockKey);
      expect(block, findsOneWidget);
      expect(find.text('Python'), findsOneWidget);
      final prompt = tester.getBottomLeft(find.text(_q1.prompt));
      expect(tester.getTopLeft(block).dy - prompt.dy, 12);
      final code = tester.widget<AppCodeBlock>(block);
      expect(code.size, AppCodeBlockSize.regular);
      expect(code.maxHeight, isNull);
    });

    testWidgets('a question without code shows none', (tester) async {
      const plain = Question(
        id: 'p',
        prompt: 'What is RAM?',
        options: ['Memory', 'Disk'],
        correctIndex: 0,
      );
      await _pump(
        tester,
        const QuestionPrompt(prompt: 'What is RAM?', question: plain),
      );
      expect(find.byType(AppCodeBlock), findsNothing);
      expect(QuestionCode.has(plain), isFalse);
      expect(QuestionCode.has(plain.copyWith(code: '  ')), isFalse);
    });
  });

  group('RoundPrompt (Boss Fight, Semester Rush)', () {
    testWidgets('code is compact and capped; longer code scrolls inside', (
      tester,
    ) async {
      final long = _q1.copyWith(
        code: [for (var i = 0; i < 20; i++) 'x = $i'].join('\n'),
      );
      await _pump(
        tester,
        RoundPrompt(
          round: BossFightRound(
            question: long,
            mode: QuestionType.multipleChoice,
            answer: long.options[long.correctIndex],
            options: long.options,
            correctIndex: long.correctIndex,
          ),
        ),
        width: 328,
      );
      final code = tester.widget<AppCodeBlock>(
        find.byKey(QuestionCode.blockKey),
      );
      expect(code.size, AppCodeBlockSize.compact);
      expect(code.maxHeight, QuestionCode.compactMaxHeight);
      expect(
        tester.getSize(find.byKey(const ValueKey('code-scroll-y'))).height,
        QuestionCode.compactMaxHeight,
      );
      expect(tester.takeException(), isNull);
    });
  });

  test('Standard formats keep the code when they turn a question', () {
    for (final format in QuizFormat.values) {
      final turned = QuizFormats.turn(
        sampleProgrammingBasicsQuestions,
        format,
        7,
      );
      for (final q in turned) {
        expect(q.code, isNotNull, reason: '${format.name} ${q.id}');
        expect(q.codeLanguage, isNotNull, reason: '${format.name} ${q.id}');
      }
    }
  });

  group('the question screen', () {
    for (final size in questionSizes) {
      testWidgets(
        'shows the code at ${size.width.toInt()} with large text, no overflow',
        (tester) async {
          await openQuestion(
            tester,
            attempts: QuestionAttempts(
              newAttempt(quizId: programmingBasicsQuizId, total: 8),
            ),
            questions: sampleProgrammingBasicsQuestions,
            quizTitle: sampleProgrammingBasicsQuiz.title,
            size: size,
            textScale: questionLargeText,
          );
          expect(find.byKey(QuestionCode.blockKey), findsOneWidget);
          expect(find.text('Python'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
