import 'package:classmeet/core/assets/app_images.dart';
import 'package:classmeet/core/widgets/display/app_illustration.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_mode_card.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_mode_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import 'play_hub_widget_helpers.dart';

final _grid = find.byType(PlayHubModeGrid);

Finder _card(GameMode mode) => find.byKey(PlayHubModeGrid.cardKey(mode));

Rect _in(WidgetTester tester, GameMode mode) =>
    rectIn(tester, _grid, _card(mode));

Future<void> _pump(
  WidgetTester tester, {
  ValueChanged<GameMode>? onSelect,
  Map<GameMode, AppImage> art = const {},
  double width = designWidth,
  double textScale = 1,
}) => pumpHubWidget(
  tester,
  PlayHubModeGrid(onSelect: onSelect, art: art),
  width: width,
  textScale: textScale,
);

void main() {
  setUpAll(loadAppFonts);

  group('PlayHubModeGrid: the design (frame 122, "Frame 1193")', () {
    testWidgets('394x218: two rows of two 193x101 cards, 8 and 16 apart', (
      tester,
    ) async {
      await _pump(tester);

      expect(tester.getSize(_grid), const Size(designWidth, 218));
      const size = Size(193, 101);
      expect(_in(tester, GameMode.standard), const Offset(0, 0) & size);
      expect(_in(tester, GameMode.streakRun), const Offset(201, 0) & size);
      expect(_in(tester, GameMode.reviewerQuest), const Offset(0, 117) & size);
      expect(_in(tester, GameMode.quizBattle), const Offset(201, 117) & size);
    });

    testWidgets('the modes come in the order of the design', (tester) async {
      await _pump(tester);

      final tops = [
        for (final mode in PlayHubModeGrid.modes)
          tester.getTopLeft(find.text(mode.label)),
      ];
      // Standard, Streak Run / Reviewer Quest, Quiz Battle: left to right,
      // then down.
      expect(tops[0].dy, tops[1].dy);
      expect(tops[2].dy, tops[3].dy);
      expect(tops[0].dx, lessThan(tops[1].dx));
      expect(tops[2].dx, lessThan(tops[3].dx));
      expect(tops[2].dy, greaterThan(tops[0].dy));
      expect(PlayHubModeGrid.modes, [
        GameMode.standard,
        GameMode.streakRun,
        GameMode.reviewerQuest,
        GameMode.quizBattle,
      ], reason: 'the grid fills its rows in this order');
    });
  });

  group('PlayHubModeGrid: taps', () {
    testWidgets('each card reports its mode', (tester) async {
      final picked = <GameMode>[];
      await _pump(tester, onSelect: picked.add);

      for (final mode in PlayHubModeGrid.modes) {
        await tester.tap(_card(mode));
      }
      expect(picked, PlayHubModeGrid.modes);
    });

    testWidgets('without a callback every card is static', (tester) async {
      await _pump(tester);

      for (final mode in PlayHubModeGrid.modes) {
        expect(
          find.descendant(
            of: _card(mode),
            matching: find.byType(GestureDetector),
          ),
          findsNothing,
          reason: mode.name,
        );
      }
    });
  });

  group('PlayHubModeGrid: other sizes and art', () {
    testWidgets('the smallest phone: 160 wide cards, no overflow', (
      tester,
    ) async {
      await _pump(tester, width: narrowWidth);

      expect(tester.takeException(), isNull);
      expect(_in(tester, GameMode.standard).width, 160);
      expect(_in(tester, GameMode.streakRun).left, 168);
    });

    testWidgets('the cards of a row stay as tall as the taller one', (
      tester,
    ) async {
      await _pump(tester, width: narrowWidth, textScale: largeText);

      expect(tester.takeException(), isNull);
      for (final (left, right) in [
        (GameMode.standard, GameMode.streakRun),
        (GameMode.reviewerQuest, GameMode.quizBattle),
      ]) {
        expect(
          _in(tester, left).height,
          _in(tester, right).height,
          reason: '${left.name} and ${right.name}',
        );
      }
      // The caption of "Keep the combo alive" wraps at this size.
      expect(
        _in(tester, GameMode.streakRun).height,
        greaterThan(PlayHubModeCard.height),
      );
      // The rows keep 16 between them.
      expect(
        _in(tester, GameMode.reviewerQuest).top -
            _in(tester, GameMode.standard).bottom,
        16,
      );
    });

    testWidgets('gives each card the art of its mode', (tester) async {
      await _pump(tester);
      expect(find.byType(AppIllustration), findsNothing);

      await _pump(tester, art: {GameMode.streakRun: AppImages.playResultsOwl});
      expect(find.byType(AppIllustration), findsOneWidget);
      expect(
        find.descendant(
          of: _card(GameMode.streakRun),
          matching: find.byType(AppIllustration),
        ),
        findsOneWidget,
      );
    });
  });
}
