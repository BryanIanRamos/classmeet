import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/display/app_card.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_quiz_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../../home/home_test_helpers.dart' show richLine;
import 'play_hub_widget_helpers.dart';

const _quiz = Quiz(
  id: 'intro-computing',
  title: 'Intro to Computing Quiz',
  classCode: 'ITE13',
  questionCount: 20,
  difficulty: Difficulty.mixed,
  bestPercent: 85,
);

final _row = find.byType(PlayHubQuizRow);

Rect _in(WidgetTester tester, Finder finder) => rectIn(tester, _row, finder);

Future<void> _pump(
  WidgetTester tester, {
  Quiz quiz = _quiz,
  VoidCallback? onTap,
  double width = designWidth,
  double textScale = 1,
}) => pumpHubWidget(
  tester,
  PlayHubQuizRow(quiz: quiz, onTap: onTap),
  width: width,
  textScale: textScale,
);

void main() {
  setUpAll(loadAppFonts);

  group('PlayHubQuizRow: the design (frame 122, "Frame 1147")', () {
    testWidgets('394x86: no fill, a Grey-300 border, radius 16', (
      tester,
    ) async {
      await _pump(tester, onTap: () {});

      expect(tester.getSize(_row), const Size(designWidth, 86));
      final decoration = cardDecoration(tester, _row);
      expect(decoration.color, Colors.transparent);
      expect(borderColorOf(decoration), AppColors.grey300);
      expect(decoration.borderRadius, BorderRadius.circular(16));
    });

    testWidgets('the icon sits in a 40 slot at the top of the text block', (
      tester,
    ) async {
      await _pump(tester, onTap: () {});

      // 1 + 16 in and down; the 24 glyph is centred in the 40 slot.
      final icon = _in(tester, find.byIcon(AppIcons.squarePen));
      expect(icon.size, const Size(24, 24));
      expect(icon.topLeft, const Offset(17 + 8, 17 + 8));
      expect(
        tester.widget<Icon>(find.byIcon(AppIcons.squarePen)).color,
        AppColors.plume500,
      );
    });

    testWidgets('the title and the details: S1 over C1, 10 after the icon', (
      tester,
    ) async {
      await _pump(tester, onTap: () {});

      final title = _in(tester, find.text('Intro to Computing Quiz'));
      expect(title.topLeft, const Offset(17 + 40 + 10, 17));
      expect(title.height, 28);
      final style = styleOf(tester, 'Intro to Computing Quiz');
      expect(style.fontSize, AppTypography.s1.fontSize);
      expect(style.fontWeight, AppTypography.s1.fontWeight);
      expect(style.color, AppColors.grey900);

      // 4 above the 16 tall line, 4 below: the text block is 52 tall.
      final details = _in(tester, richLine('ITE13 · 20 questions · Best 85%'));
      expect(details.top, 17 + 28 + 4);
      expect(details.height, 16);
      expect(details.left, title.left);
      expect(details.bottom, 17 + 52 - 4);
    });

    testWidgets('the chevron is Plume-500, 9 from the edge, centred', (
      tester,
    ) async {
      await _pump(tester, onTap: () {});

      final chevron = _in(tester, find.byIcon(AppIcons.chevronRight));
      expect(chevron.size, const Size(24, 24));
      // The design's 368 wide row leaves it 9 from the card's edge.
      expect(chevron.right, designWidth - 9);
      expect(chevron.center.dy, 43);
      expect(
        tester.widget<Icon>(find.byIcon(AppIcons.chevronRight)).color,
        AppColors.plume500,
      );
    });

    testWidgets('the details are C1 Grey-500 with a dot between the parts', (
      tester,
    ) async {
      await _pump(tester, onTap: () {});

      final line = tester.widget<RichText>(
        richLine('ITE13 · 20 questions · Best 85%'),
      );
      expect(line.text.style!.fontSize, AppTypography.c1.fontSize);
      expect(line.text.style!.color, AppColors.grey500);
      expect(line.maxLines, 1);
    });
  });

  group('PlayHubQuizRow: what the quiz changes', () {
    testWidgets('a generated quiz has the clipboard, a manual one the pen', (
      tester,
    ) async {
      await _pump(tester, quiz: _quiz.copyWith(isAiGenerated: true));
      expect(find.byIcon(AppIcons.clipboardCheck), findsOneWidget);
      expect(find.byIcon(AppIcons.squarePen), findsNothing);

      await _pump(tester);
      expect(find.byIcon(AppIcons.squarePen), findsOneWidget);
      expect(find.byIcon(AppIcons.clipboardCheck), findsNothing);
      expect(
        PlayHubQuizRow.iconOf(_quiz.copyWith(isAiGenerated: true)),
        AppIcons.clipboardCheck,
      );
      expect(PlayHubQuizRow.iconOf(_quiz), AppIcons.squarePen);
    });

    test('the details list the class, the size and the best score', () {
      expect(PlayHubQuizRow.detailsOf(_quiz), [
        'ITE13',
        '20 questions',
        'Best 85%',
      ]);
      // Not taken yet: no best score. One question: singular. No class code:
      // left out.
      expect(
        PlayHubQuizRow.detailsOf(
          const Quiz(
            id: 'q',
            title: 'T',
            classCode: '',
            questionCount: 1,
            difficulty: Difficulty.easy,
          ),
        ),
        ['1 question'],
      );
      expect(PlayHubQuizRow.detailsOf(_quiz.copyWith(bestPercent: 0)), [
        'ITE13',
        '20 questions',
        'Best 0%',
      ]);
    });

    testWidgets('a quiz that was not taken shows no best score', (
      tester,
    ) async {
      await _pump(
        tester,
        quiz: const Quiz(
          id: 'q',
          title: 'Fresh quiz',
          classCode: 'CSC126',
          questionCount: 10,
          difficulty: Difficulty.hard,
        ),
      );

      expect(richLine('CSC126 · 10 questions'), findsOneWidget);
      expect(find.textContaining('Best'), findsNothing);
    });
  });

  group('PlayHubQuizRow: taps and semantics', () {
    testWidgets('the whole row is the tap target', (tester) async {
      var taps = 0;
      await _pump(tester, onTap: () => taps++);

      await tester.tapAt(tester.getTopLeft(_row) + const Offset(3, 3));
      await tester.tap(find.byIcon(AppIcons.chevronRight));
      await tester.tap(find.text('Intro to Computing Quiz'));
      expect(taps, 3);
    });

    testWidgets('without a callback it is a static row', (tester) async {
      await _pump(tester);

      expect(
        find.descendant(of: _row, matching: find.byType(GestureDetector)),
        findsNothing,
      );
      expect(find.byType(AppCard), findsOneWidget);
    });

    testWidgets('pressed, the row takes a flat Grey-50 fill', (tester) async {
      await _pump(tester, onTap: () {});

      final press = await tester.startGesture(tester.getCenter(_row));
      await tester.pump();
      expect(cardDecoration(tester, _row).color, AppColors.grey50);
      await press.up();
      await tester.pump();
      expect(cardDecoration(tester, _row).color, Colors.transparent);
    });

    testWidgets('reads as one button: title, class, size and best score', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, onTap: () {});

      expect(
        tester.getSemantics(_row),
        matchesSemantics(
          label: 'Intro to Computing Quiz, ITE13, 20 questions, Best 85%',
          isButton: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });
  });

  group('PlayHubQuizRow: other sizes', () {
    testWidgets('the smallest phone: the title still fits on one line', (
      tester,
    ) async {
      await _pump(tester, onTap: () {}, width: narrowWidth);

      expect(tester.takeException(), isNull);
      expect(tester.getSize(_row), const Size(narrowWidth, 86));
      expect(_in(tester, find.text('Intro to Computing Quiz')).height, 28);
      expect(
        _in(tester, find.byIcon(AppIcons.chevronRight)).right,
        (narrowWidth - 9),
      );
    });

    testWidgets('a long title takes two lines; the chevron stays centred', (
      tester,
    ) async {
      await _pump(
        tester,
        quiz: _quiz.copyWith(
          title:
              'The complete introduction to computing, programming and '
              'everything else a first-year student needs to know',
        ),
        onTap: () {},
        width: narrowWidth,
      );

      expect(tester.takeException(), isNull);
      final size = tester.getSize(_row);
      expect(size.height, greaterThan(86));
      final chevron = _in(tester, find.byIcon(AppIcons.chevronRight));
      expect(chevron.center.dy, closeTo(size.height / 2, 0.01));
    });

    testWidgets('large text on the smallest phone grows without overflow', (
      tester,
    ) async {
      await _pump(
        tester,
        onTap: () {},
        width: narrowWidth,
        textScale: largeText,
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(_row).height, greaterThan(86));
    });
  });
}
