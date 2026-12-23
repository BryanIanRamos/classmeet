import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_spacing.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/feedback/app_progress_bar.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/features/play/presentation/widgets/question_header.dart';
import 'package:classmeet/features/play/presentation/widgets/question_hearts.dart';
import 'package:classmeet/features/play/presentation/widgets/question_prompt.dart';
import 'package:classmeet/features/play/presentation/widgets/quiz_pill.dart';
import 'package:classmeet/features/play/presentation/widgets/round_prompt.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../question_test_helpers.dart';

QuestionHeader _header({
  int number = 1,
  int total = 20,
  GameMode mode = GameMode.reviewerQuest,
  AttemptKind kind = AttemptKind.game,
  String typeLabel = 'Multiple choice',
  int hearts = 5,
  int maxHearts = Attempt.maxHearts,
  bool answered = false,
}) => QuestionHeader(
  number: number,
  total: total,
  mode: mode,
  kind: kind,
  typeLabel: typeLabel,
  heartsLeft: hearts,
  maxHearts: maxHearts,
  answered: answered,
);

Rect _pill(WidgetTester tester, int index) =>
    tester.getRect(find.byType(QuizPill).at(index));

Color? _heartColor(WidgetTester tester, int index) =>
    tester.widget<Icon>(find.byKey(ValueKey('heart-$index'))).color;

void main() {
  // Real type, so the pills are as wide as the design's.
  setUpAll(loadAppFonts);

  group('QuestionHeader (frames 124-126, "Frame 12")', () {
    testWidgets('is 394 by 72 and lays out like the design', (tester) async {
      await pumpQuestionWidget(tester, _header());
      expect(tester.getSize(find.byType(QuestionHeader)), const Size(394, 72));

      // The bar: 370 by 8, 12 in and 12 + 4 down.
      final bar = tester.getRect(find.byType(AppProgressBar));
      expect(bar.left, 12);
      expect(bar.top, 16);
      expect(bar.size, const Size(370, 8));

      // The row of 24 starts 8 under the bar's padding.
      final mode = _pill(tester, 0);
      expect(mode.left, 12);
      expect(mode.top, 36);
      expect(mode.height, 24);
      expect(mode.width, closeTo(117, 1));

      final type = _pill(tester, 1);
      expect(type.left - mode.right, 12, reason: 'the pills are 12 apart');
      expect(type.height, 22, reason: 'no icon, so 2 shorter');
      expect(type.center.dy, mode.center.dy, reason: 'centred on the row');
      expect(type.width, closeTo(89, 1));

      // The five hearts: 16 each, 4 apart, ending 12 from the edge.
      final hearts = tester.getRect(find.byType(QuestionHearts));
      expect(hearts.size, const Size(96, 16));
      expect(hearts.right, 394 - 12);
      expect(hearts.center.dy, mode.center.dy);
    });

    testWidgets('colours: grey mode pill, Sage type pill, Ember hearts', (
      tester,
    ) async {
      await pumpQuestionWidget(tester, _header());
      BoxDecoration decoration(int pill) =>
          tester
                  .widget<Container>(
                    find
                        .descendant(
                          of: find.byType(QuizPill).at(pill),
                          matching: find.byType(Container),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      Text label(String text) => tester.widget<Text>(find.text(text));

      expect(decoration(0).color, AppColors.grey100);
      expect(decoration(0).borderRadius, BorderRadius.circular(12));
      expect(label('Reviewer Quest').style!.color, AppColors.grey500);
      expect(
        label('Reviewer Quest').style!.fontSize,
        AppTypography.c3.fontSize,
      );
      final swords = tester.widget<Icon>(find.byIcon(AppIcons.swords));
      expect(swords.color, AppColors.sage500);
      expect(swords.size, 16);

      expect(decoration(1).color, AppColors.sage100);
      expect(label('Multiple choice').style!.color, AppColors.sage500);

      for (var i = 0; i < 5; i++) {
        expect(_heartColor(tester, i), AppColors.ember300);
      }
    });

    testWidgets('names the mode and the type of the question', (tester) async {
      await pumpQuestionWidget(
        tester,
        _header(mode: GameMode.streakRun, typeLabel: 'True or false'),
      );
      expect(find.text('Streak Run'), findsOneWidget);
      expect(find.byIcon(AppIcons.flame), findsOneWidget);
      expect(find.text('True or false'), findsOneWidget);
      expect(find.text('Reviewer Quest'), findsNothing);
    });

    testWidgets('the bar fills with the questions done before this one', (
      tester,
    ) async {
      await pumpQuestionWidget(tester, _header(number: 2));
      final bar = tester.widget<AppProgressBar>(find.byType(AppProgressBar));
      expect(bar.value, 0.05);
      expect(bar.flatFill, isFalse, reason: 'v2: the fill ends round');
      expect(bar.semanticLabel, 'Quiz progress');
      expect(
        tester.getSize(find.byKey(const ValueKey('progress-fill'))).width,
        closeTo(18.5, 1e-6),
        reason: 'QS2 draws 19',
      );
    });

    testWidgets('an answered question counts as done (GQ, INC-66)', (
      tester,
    ) async {
      await pumpQuestionWidget(
        tester,
        _header(number: 2, total: 10, answered: true),
      );
      expect(
        tester.widget<AppProgressBar>(find.byType(AppProgressBar)).value,
        0.2,
        reason: 'GQ2 draws 74 of 370',
      );
      await pumpQuestionWidget(
        tester,
        _header(number: 10, total: 10, answered: true),
      );
      expect(
        tester.widget<AppProgressBar>(find.byType(AppProgressBar)).value,
        1,
        reason: 'GQ26 and GQ27 draw the bar full',
      );
    });

    testWidgets('the first question has an empty bar', (tester) async {
      await pumpQuestionWidget(tester, _header());
      expect(
        tester.widget<AppProgressBar>(find.byType(AppProgressBar)).value,
        0,
      );
    });

    testWidgets('the last question leaves its own share open', (tester) async {
      await pumpQuestionWidget(tester, _header(number: 20));
      expect(
        tester.widget<AppProgressBar>(find.byType(AppProgressBar)).value,
        0.95,
        reason: 'QS3 draws 352 of 370',
      );
    });

    for (final (kind, label) in [
      (AttemptKind.generated, 'AI-generated'),
      (AttemptKind.mistakePractice, 'Mistake practice'),
    ]) {
      testWidgets('${kind.name}: "$label" without icon or hearts, 70 tall', (
        tester,
      ) async {
        await pumpQuestionWidget(tester, _header(kind: kind));
        expect(find.text(label), findsOneWidget);
        expect(find.text('Reviewer Quest'), findsNothing);
        expect(find.byIcon(AppIcons.swords), findsNothing);
        expect(find.byType(QuestionHearts), findsNothing);
        expect(find.text('Multiple choice'), findsOneWidget);
        // QS1/QS4 "Progress and quiz mode": 12 + 16 + 8 + 22 + 12.
        expect(
          tester.getSize(find.byType(QuestionHeader)),
          const Size(394, 70),
        );
        final pill = _pill(tester, 0);
        expect(pill.height, 22);
        expect(_pill(tester, 1).left - pill.right, 12);
        final decoration =
            tester
                    .widget<Container>(
                      find
                          .descendant(
                            of: find.byType(QuizPill).first,
                            matching: find.byType(Container),
                          )
                          .first,
                    )
                    .decoration!
                as BoxDecoration;
        expect(decoration.color, AppColors.grey100);
      });
    }

    testWidgets('rejects a question outside the quiz', (tester) async {
      expect(() => _header(number: 21), throwsAssertionError);
      expect(() => _header(total: 0), throwsAssertionError);
    });

    for (final (width, scale) in const [
      (296.0, 1.0),
      (296.0, questionLargeText),
      (224.0, questionLargeText),
    ]) {
      testWidgets('wraps the pills at $width wide, text x$scale', (
        tester,
      ) async {
        await pumpQuestionWidget(
          tester,
          _header(typeLabel: 'Fill-in-the-Blanks'),
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        // The hearts keep the end of the row, whatever the pills do.
        final hearts = tester.getRect(find.byType(QuestionHearts));
        expect(hearts.right, width - 12);
        expect(hearts.width, 96);
        // Nothing sticks out of the box.
        final box = tester.getRect(find.byType(QuestionHeader));
        for (final pill in [_pill(tester, 0), _pill(tester, 1)]) {
          expect(pill.left, greaterThanOrEqualTo(box.left + 12));
          expect(pill.right, lessThanOrEqualTo(box.right - 12 + 0.01));
        }
      });
    }

    testWidgets('a narrow header puts the second pill on its own line', (
      tester,
    ) async {
      await pumpQuestionWidget(tester, _header(), width: 296);
      expect(_pill(tester, 1).top, greaterThan(_pill(tester, 0).bottom));
      expect(_pill(tester, 1).left, _pill(tester, 0).left);
    });
  });

  group('QuestionHearts', () {
    Future<void> pumpHearts(WidgetTester tester, int left, {int max = 5}) =>
        pumpQuestionWidget(
          tester,
          QuestionHearts(left: left, max: max),
          width: 200,
        );

    testWidgets('draws one heart for each of the lives', (tester) async {
      await pumpHearts(tester, 5);
      expect(find.byIcon(AppIcons.heart), findsNWidgets(5));
      for (var i = 0; i < 5; i++) {
        expect(
          tester.getSize(find.byKey(ValueKey('heart-$i'))),
          const Size(16, 16),
        );
      }
      expect(
        tester.getRect(find.byKey(const ValueKey('heart-1'))).left -
            tester.getRect(find.byKey(const ValueKey('heart-0'))).right,
        4,
      );
    });

    testWidgets('a lost heart is grey, from the end', (tester) async {
      await pumpHearts(tester, 3);
      expect(
        [for (var i = 0; i < 5; i++) _heartColor(tester, i)],
        [
          QuestionHearts.fullColor,
          QuestionHearts.fullColor,
          QuestionHearts.fullColor,
          QuestionHearts.lostColor,
          QuestionHearts.lostColor,
        ],
      );
      expect(QuestionHearts.lostColor, AppColors.grey300);
    });

    testWidgets('no hearts left, and more than there are', (tester) async {
      await pumpHearts(tester, 0);
      expect([
        for (var i = 0; i < 5; i++) _heartColor(tester, i),
      ], everyElement(QuestionHearts.lostColor));
      await pumpHearts(tester, 9);
      expect([
        for (var i = 0; i < 5; i++) _heartColor(tester, i),
      ], everyElement(QuestionHearts.fullColor));
      await pumpHearts(tester, -2);
      expect([
        for (var i = 0; i < 5; i++) _heartColor(tester, i),
      ], everyElement(QuestionHearts.lostColor));
    });

    testWidgets('follows the number of lives of the run', (tester) async {
      await pumpHearts(tester, 2, max: 3);
      expect(find.byIcon(AppIcons.heart), findsNWidgets(3));
    });

    testWidgets('screen readers hear the count once', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpHearts(tester, 4);
      expect(find.bySemanticsLabel('4 of 5 hearts left'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('heart-')), findsNothing);
      handle.dispose();
    });
  });

  group('QuestionPrompt (frames 124-126, "Frame 1257")', () {
    testWidgets('the topic in capitals over the question, 4 apart', (
      tester,
    ) async {
      await pumpQuestionWidget(
        tester,
        QuestionPrompt(
          prompt: designQuestion.prompt,
          category: 'Intro to Computing',
        ),
        width: 370,
      );
      expect(find.text('INTRO TO COMPUTING'), findsOneWidget);
      final topic = tester.getRect(find.text('INTRO TO COMPUTING'));
      final question = tester.getRect(find.text(designQuestion.prompt));
      expect(topic.height, 20, reason: 'B3 is 14 on 20');
      expect(question.top - topic.bottom, 4);
      expect(question.height, 56, reason: 'two lines of S1, 18 on 28');
      expect(tester.getSize(find.byType(QuestionPrompt)), const Size(370, 80));

      final topicStyle = tester.widget<Text>(find.text('INTRO TO COMPUTING'));
      expect(topicStyle.style!.color, AppColors.grey500);
      expect(topicStyle.style!.fontSize, AppTypography.b3.fontSize);
      final questionStyle = tester.widget<Text>(
        find.text(designQuestion.prompt),
      );
      expect(questionStyle.style!.color, AppColors.grey900);
      expect(questionStyle.style!.fontSize, AppTypography.s1.fontSize);
      expect(questionStyle.style!.fontWeight, AppTypography.s1.fontWeight);
    });

    testWidgets('no topic, or a blank one, leaves only the question', (
      tester,
    ) async {
      for (final category in [null, '', '   ']) {
        await pumpQuestionWidget(
          tester,
          QuestionPrompt(prompt: 'Why?', category: category),
          width: 370,
        );
        expect(find.byType(Text), findsOneWidget);
        expect(tester.getSize(find.byType(QuestionPrompt)).height, 28);
      }
    });

    testWidgets('a turned question shows its claim or its pattern (D-37)', (
      tester,
    ) async {
      await pumpQuestionWidget(
        tester,
        const QuestionPrompt(prompt: 'The brain of the computer.'),
        width: 370,
      );
      expect(find.byType(RoundClaim), findsNothing);
      expect(find.byType(RoundPattern), findsNothing);

      await pumpQuestionWidget(
        tester,
        const QuestionPrompt(
          prompt: 'The brain of the computer.',
          claim: 'Monitor',
        ),
        width: 370,
      );
      expect(find.text(RoundClaim.heading), findsOneWidget);
      expect(find.text('Monitor'), findsOneWidget);
      final prompt = tester.getRect(find.text('The brain of the computer.'));
      expect(
        tester.getRect(find.byType(RoundClaim)).top - prompt.bottom,
        AppSpacing.sm,
      );

      await pumpQuestionWidget(
        tester,
        const QuestionPrompt(
          prompt: 'The brain of the computer.',
          pattern: 'C_U',
        ),
        width: 370,
      );
      expect(find.byType(RoundClaim), findsNothing);
      expect(find.text('C_U'), findsOneWidget);
    });

    testWidgets('long texts wrap and nothing overflows', (tester) async {
      await pumpQuestionWidget(
        tester,
        QuestionPrompt(
          claim: 'A long claim ' * 20,
          pattern: 'K_y_o_r_ ' * 10,
          prompt: 'Why ' * 60,
          category: 'Understanding the Self, Society and the Modern World ' * 2,
        ),
        width: 200,
        textScale: questionLargeText,
        scrollable: true,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
