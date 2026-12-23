import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_reward_day.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import 'play_hub_widget_helpers.dart';

/// The slot of one day on the 428 frame: 360 shared by seven.
const _slot = 360 / 7;

final _day = find.byType(PlayHubRewardDay);

Finder _circle() => find.byWidgetPredicate(
  (w) =>
      w is DecoratedBox &&
      w.decoration is BoxDecoration &&
      (w.decoration as BoxDecoration).shape == BoxShape.circle,
);

Finder _pill() => find.byWidgetPredicate(
  (w) =>
      w is DecoratedBox &&
      w.decoration is BoxDecoration &&
      (w.decoration as BoxDecoration).borderRadius != null,
);

Color? _fill(WidgetTester tester, Finder box) =>
    (tester.widget<DecoratedBox>(box).decoration as BoxDecoration).color;

/// The two halves of the connecting line: the [ColoredBox]es 1 tall.
List<ColoredBox> _lineHalves(WidgetTester tester) => tester
    .widgetList<ColoredBox>(
      find.descendant(of: _day, matching: find.byType(ColoredBox)),
    )
    .toList();

Future<void> _pump(
  WidgetTester tester, {
  int day = 3,
  PlayHubRewardLook look = PlayHubRewardLook.claimed,
  Color? lineBefore,
  Color? lineAfter,
  String? semanticLabel,
  double width = _slot,
  double textScale = 1,
}) => pumpHubWidget(
  tester,
  PlayHubRewardDay(
    day: day,
    look: look,
    lineBefore: lineBefore,
    lineAfter: lineAfter,
    semanticLabel: semanticLabel,
  ),
  width: width,
  textScale: textScale,
);

void main() {
  setUpAll(loadAppFonts);

  group('PlayHubRewardDay: the look of a day', () {
    testWidgets('claimed: a Sage-500 circle with a Plume-50 check', (
      tester,
    ) async {
      await _pump(tester);

      expect(_fill(tester, _circle()), AppColors.sage500);
      final icon = tester.widget<Icon>(find.byIcon(AppIcons.check));
      expect(icon.color, AppColors.plume50);
      expect(icon.size, 16);
      expect(_fill(tester, _pill()), AppColors.sage500);
      expect(styleOf(tester, 'Day 3').color, AppColors.sage50);
    });

    testWidgets('upcoming: a white circle, a Sage-300 gift and label', (
      tester,
    ) async {
      await _pump(tester, day: 5, look: PlayHubRewardLook.upcoming);

      expect(_fill(tester, _circle()), AppColors.white);
      expect(
        tester.widget<Icon>(find.byIcon(AppIcons.gift)).color,
        (AppColors.sage300),
      );
      expect(_fill(tester, _pill()), AppColors.white);
      expect(styleOf(tester, 'Day 5').color, AppColors.sage300);
    });

    testWidgets('the big reward: Talon-300 with a Talon-700 gift and label', (
      tester,
    ) async {
      await _pump(tester, day: 7, look: PlayHubRewardLook.grand);

      expect(_fill(tester, _circle()), AppColors.talon300);
      expect(
        tester.widget<Icon>(find.byIcon(AppIcons.gift)).color,
        (AppColors.talon700),
      );
      expect(_fill(tester, _pill()), AppColors.talon300);
      expect(styleOf(tester, 'Day 7').color, AppColors.talon700);
    });

    testWidgets('the pill text is C3 Bold (INC-7: the design has 6/14)', (
      tester,
    ) async {
      await _pump(tester);
      final style = styleOf(tester, 'Day 3');
      expect(style.fontSize, AppTypography.c3Bold.fontSize);
      expect(style.fontWeight, AppTypography.c3Bold.fontWeight);
      expect(PlayHubRewardDay.labelFor(3), 'Day 3');
    });
  });

  group('PlayHubRewardDay: geometry (spec 122, "Frame 1313")', () {
    testWidgets('a 40 circle over a 14 tall 40 wide pill, 2 apart', (
      tester,
    ) async {
      await _pump(tester);

      final circle = rectIn(tester, _day, _circle());
      expect(circle.size, const Size(40, 40));
      // Centred in the slot.
      expect(circle.center.dx, closeTo(_slot / 2, 0.01));
      expect(circle.top, 0);
      final icon = rectIn(tester, _day, find.byIcon(AppIcons.check));
      expect(icon.center, circle.center);

      final pill = rectIn(tester, _day, _pill());
      expect(pill.size, const Size(40, 14));
      expect(pill.top, 42);
      expect(pill.center.dx, closeTo(_slot / 2, 0.01));
      expect(tester.getSize(_day).height, 56);
    });

    testWidgets(
      'the line is 1 thick, 22 down, a half each side of the middle',
      (tester) async {
        await _pump(
          tester,
          lineBefore: AppColors.sage300,
          lineAfter: AppColors.white,
        );

        final halves = _lineHalves(tester);
        expect(halves.map((h) => h.color), [
          AppColors.sage300,
          AppColors.white,
        ]);
        final boxes = find.descendant(
          of: _day,
          matching: find.byType(ColoredBox),
        );
        final first = rectIn(tester, _day, boxes.at(0));
        final second = rectIn(tester, _day, boxes.at(1));
        expect(first.top, 21.5);
        expect(first.height, 1);
        expect(first.left, 0);
        expect(first.width, closeTo(_slot / 2, 0.01));
        expect(second.right, closeTo(_slot, 0.01));
        expect(second.left, closeTo(_slot / 2, 0.01));
      },
    );

    testWidgets('an end of the strip draws no line on its outer side', (
      tester,
    ) async {
      await _pump(tester, lineAfter: AppColors.sage300);

      final halves = _lineHalves(tester);
      expect(halves.map((h) => h.color), [
        Colors.transparent,
        AppColors.sage300,
      ]);
    });

    testWidgets('the circle covers the line', (tester) async {
      await _pump(
        tester,
        lineBefore: AppColors.sage300,
        lineAfter: AppColors.sage300,
      );

      // The line is painted first, so the circle (later in the stack) is
      // above it.
      final stack = find.descendant(of: _day, matching: find.byType(Stack));
      final children = tester.widget<Stack>(stack.first).children;
      expect(children.first, isA<Positioned>());
      expect(children.last, isNot(isA<Positioned>()));
    });
  });

  group('PlayHubRewardDay: sizes and semantics', () {
    testWidgets('fits a 42 slot (the smallest phone) without overflow', (
      tester,
    ) async {
      await _pump(tester, width: 42);
      expect(tester.takeException(), isNull);
      expect(rectIn(tester, _day, _circle()).size, const Size(40, 40));
    });

    testWidgets('a large text size shrinks the label to the pill', (
      tester,
    ) async {
      await _pump(tester, day: 7, textScale: 2);

      expect(tester.takeException(), isNull);
      final text = tester.getRect(find.text('Day 7'));
      final pill = tester.getRect(_pill());
      expect(text.width, lessThanOrEqualTo(pill.width));
    });

    testWidgets('reads as one phrase, its own or "Day n"', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester);
      expect(tester.getSemantics(_day).label, 'Day 3');

      await _pump(tester, semanticLabel: 'Day 3, claimed');
      expect(tester.getSemantics(_day).label, 'Day 3, claimed');
      semantics.dispose();
    });
  });
}
