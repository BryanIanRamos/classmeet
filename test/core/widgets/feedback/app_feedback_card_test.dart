import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/feedback/app_feedback_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';

const _explanation =
    'The CPU executes program instructions and performs calculations and '
    'control operations.';
const _source = 'Based on your Week 1: Computer Basics Reviewer';

Future<void> _pump(
  WidgetTester tester,
  Widget card, {
  double width = 370,
  double textScale = 1,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: card),
        ),
      ),
    ),
  );
}

const _correct = AppFeedbackCard(
  correct: true,
  answer: 'Central Processing Unit',
  explanation: _explanation,
  source: _source,
  points: 10,
);

const _revealed = AppFeedbackCard(
  correct: false,
  answer: 'Central Processing Unit',
  explanation: _explanation,
  source: _source,
);

BoxDecoration _decoration(WidgetTester tester) =>
    tester
            .widget<DecoratedBox>(
              find
                  .descendant(
                    of: find.byType(AppFeedbackCard),
                    matching: find.byType(DecoratedBox),
                  )
                  .first,
            )
            .decoration
        as BoxDecoration;

void main() {
  // Real type, so the wraps and heights are the shipped ones (the spec's 112
  // and 110 depend on the explanation taking two lines).
  setUpAll(loadAppFonts);

  group('frame 125, the right answer', () {
    testWidgets('says "Nice work!" with its points, explanation and source', (
      tester,
    ) async {
      await _pump(tester, _correct);
      expect(find.text('Nice work!'), findsOneWidget);
      expect(find.text('+10 points'), findsOneWidget);
      expect(find.text(_explanation), findsOneWidget);
      expect(find.text(_source), findsOneWidget);
      expect(find.textContaining('Correct answer'), findsNothing);
    });

    testWidgets('is 370 by 112, 12 inside with 12 between rows', (
      tester,
    ) async {
      await _pump(tester, _correct);
      final card = tester.getRect(find.byType(AppFeedbackCard));
      expect(card.size, const Size(370, 112));

      final icon = tester.getRect(find.byIcon(AppIcons.circleCheck));
      expect(icon.size, const Size(16, 16));
      expect(icon.left - card.left, 12);

      final title = tester.getRect(find.text('Nice work!'));
      expect(title.left - icon.right, 12);

      final chip = tester.getRect(
        find.byKey(const ValueKey('feedback-points')),
      );
      expect(chip.height, 22);
      expect(card.right - chip.right, 12, reason: 'the chip ends the row');
      expect(chip.top - card.top, 12);

      final explanation = tester.getRect(find.text(_explanation));
      expect(explanation.left - card.left, 12);
      expect(explanation.top - chip.bottom, 12);

      final source = tester.getRect(find.text(_source));
      expect(source.top - explanation.bottom, 12);
      expect(card.bottom - source.bottom, 12);
    });

    testWidgets('colours: Sprout card and title, grey text, 50% black source', (
      tester,
    ) async {
      await _pump(tester, _correct);
      final decoration = _decoration(tester);
      expect(decoration.color, AppColors.sprout50);
      expect(decoration.borderRadius, BorderRadius.circular(16));
      expect(decoration.border, isNull);

      final icon = tester.widget<Icon>(find.byIcon(AppIcons.circleCheck));
      expect(icon.color, AppColors.sprout700);
      final title = tester.widget<Text>(find.text('Nice work!')).style!;
      expect(title.color, AppColors.sprout700);
      expect(title.fontSize, AppTypography.b4.fontSize);
      expect(title.fontWeight, AppTypography.b4.fontWeight);

      final explanation = tester.widget<Text>(find.text(_explanation)).style!;
      expect(explanation.color, AppColors.grey900);
      expect(explanation.fontSize, AppTypography.c3.fontSize);
      final source = tester.widget<Text>(find.text(_source)).style!;
      expect(source.color, AppColors.black50);
      expect(source.fontSize, AppTypography.c3.fontSize);
    });

    testWidgets('the points chip: Sprout-300, radius 12, C3 grey', (
      tester,
    ) async {
      await _pump(tester, _correct);
      final chip = tester.widget<DecoratedBox>(
        find.byKey(const ValueKey('feedback-points')),
      );
      final decoration = chip.decoration as BoxDecoration;
      expect(decoration.color, AppColors.sprout300);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      final text = tester.widget<Text>(find.text('+10 points')).style!;
      expect(text.color, AppColors.grey900);
      expect(text.fontSize, AppTypography.c3.fontSize);
      // 8 at the sides, 4 above and below.
      final box = tester.getRect(find.byKey(const ValueKey('feedback-points')));
      final label = tester.getRect(find.text('+10 points'));
      expect(label.left - box.left, 8);
      expect(box.right - label.right, 8);
      expect(label.top - box.top, 4);
    });
  });

  group('frame 126, the revealed answer', () {
    testWidgets('names the right option, with no chip', (tester) async {
      await _pump(tester, _revealed);
      expect(
        find.text('Correct answer: Central Processing Unit'),
        findsOneWidget,
      );
      expect(find.text('Nice work!'), findsNothing);
      expect(find.byKey(const ValueKey('feedback-points')), findsNothing);
      expect(find.text(_explanation), findsOneWidget);
      expect(find.text(_source), findsOneWidget);
    });

    testWidgets('is 370 by 110: the title row is 20 tall without the chip', (
      tester,
    ) async {
      await _pump(tester, _revealed);
      expect(
        tester.getSize(find.byType(AppFeedbackCard)),
        const Size(370, 110),
      );
    });
  });

  group('without the extras', () {
    testWidgets('a title only is 44 tall: 12 + 20 + 12', (tester) async {
      await _pump(tester, const AppFeedbackCard(correct: true, answer: 'X'));
      expect(tester.getSize(find.byType(AppFeedbackCard)).height, 44);
    });

    testWidgets('no source leaves the explanation last (the daily quiz)', (
      tester,
    ) async {
      await _pump(
        tester,
        const AppFeedbackCard(
          correct: true,
          answer: 'X',
          explanation: _explanation,
        ),
      );
      expect(find.text(_source), findsNothing);
      final card = tester.getRect(find.byType(AppFeedbackCard));
      final explanation = tester.getRect(find.text(_explanation));
      expect(card.bottom - explanation.bottom, 12);
    });

    testWidgets('points of 0 or none show no chip; 1 is singular', (
      tester,
    ) async {
      for (final points in [null, 0, -3]) {
        await _pump(
          tester,
          AppFeedbackCard(correct: true, answer: 'X', points: points),
        );
        expect(find.byKey(const ValueKey('feedback-points')), findsNothing);
      }
      await _pump(
        tester,
        const AppFeedbackCard(correct: true, answer: 'X', points: 1),
      );
      expect(find.text('+1 point'), findsOneWidget);
    });
  });

  testWidgets('title and chip text are derived from the inputs', (
    tester,
  ) async {
    expect(_correct.title, 'Nice work!');
    expect(_correct.pointsLabel, '+10 points');
    expect(_revealed.title, 'Correct answer: Central Processing Unit');
    expect(_revealed.pointsLabel, isNull);
  });

  testWidgets('semantics: a live region that reads the whole card', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, _correct);
    final data = tester
        .getSemantics(find.byType(AppFeedbackCard))
        .getSemanticsData();
    expect(data.flagsCollection.isLiveRegion, isTrue);
    expect(data.label, contains('Nice work!'));
    expect(data.label, contains('+10 points'));
    expect(data.label, contains(_explanation));
    handle.dispose();
  });

  for (final (width, scale) in const [
    (296.0, 1.0),
    (296.0, 1.3),
    (200.0, 1.3),
  ]) {
    testWidgets('no overflow at $width wide, text x$scale', (tester) async {
      await _pump(
        tester,
        const AppFeedbackCard(
          correct: false,
          answer:
              'A very long right answer that needs a few lines of its own '
              'to be read in full',
          explanation: _explanation,
          source: _source,
          points: 10,
        ),
        width: width,
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
    });
  }

  group('large look (v2: QF3, QF4)', () {
    BoxDecoration deco(WidgetTester tester) =>
        tester
                .widget<DecoratedBox>(
                  find
                      .descendant(
                        of: find.byType(AppFeedbackCard),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration;

    testWidgets('a right pick: "Correct!", Sprout-50 with a Grey-300 border', (
      tester,
    ) async {
      await _pump(
        tester,
        const AppFeedbackCard(
          correct: true,
          answer: 'Keyboard',
          explanation: 'It is an input device.',
          source: 'Week 1 · Computer Basics',
          points: 10,
          look: AppFeedbackLook.large,
        ),
      );
      expect(find.text('Correct!'), findsOneWidget);
      expect(
        find.text('Correct answer: Keyboard. It is an input device.'),
        findsOneWidget,
      );
      expect(find.text('+10 points'), findsNothing, reason: 'no chip in v2');
      final d = deco(tester);
      expect(d.color, AppColors.sprout50);
      expect(d.border, Border.all(color: AppColors.grey300));
      expect(
        tester.widget<Icon>(find.byIcon(AppIcons.circleCheck)).color,
        AppColors.sprout700,
      );
      final body = tester.widget<Text>(
        find.text('Correct answer: Keyboard. It is an input device.'),
      );
      expect(body.style!.fontSize, AppTypography.b3.fontSize);
      expect(body.style!.color, AppColors.grey900);
      final source = tester.widget<Text>(find.text('Week 1 · Computer Basics'));
      expect(source.style!.fontSize, AppTypography.c1.fontSize);
      expect(source.style!.color, AppColors.grey500);
      // Border 1 + 12 + title 20 + 12 + body 20 + 12 + source 16 + 12 + 1.
      expect(tester.getSize(find.byType(AppFeedbackCard)).height, 106);
      expect(
        tester.getTopLeft(find.byIcon(AppIcons.circleCheck)) -
            tester.getTopLeft(find.byType(AppFeedbackCard)),
        const Offset(13, 15),
      );
    });

    testWidgets('a wrong pick: "Not quite", Talon-50 with a Talon-500 border', (
      tester,
    ) async {
      await _pump(
        tester,
        const AppFeedbackCard(
          correct: false,
          answer: 'Keyboard',
          look: AppFeedbackLook.large,
        ),
      );
      expect(find.text('Not quite'), findsOneWidget);
      expect(find.text('Correct answer: Keyboard.'), findsOneWidget);
      final d = deco(tester);
      expect(d.color, AppColors.talon50);
      expect(d.border, Border.all(color: AppColors.talon500));
      expect(
        tester.widget<Icon>(find.byIcon(AppIcons.circleX)).color,
        AppColors.talon500,
      );
    });

    testWidgets('no overflow at 296 wide, text x1.3', (tester) async {
      await _pump(
        tester,
        AppFeedbackCard(
          correct: false,
          answer: 'A long right answer ' * 3,
          explanation: _explanation,
          source: _source,
          look: AppFeedbackLook.large,
        ),
        width: 296,
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
