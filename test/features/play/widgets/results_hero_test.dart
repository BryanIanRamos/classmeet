import 'package:classmeet/core/assets/app_images.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/widgets/display/app_illustration.dart';
import 'package:classmeet/core/widgets/display/celebration_hero.dart';
import 'package:classmeet/features/play/presentation/widgets/results_hero.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../results_test_helpers.dart';

final _hero = find.byType(ResultsHero);

/// The fade to Sprout-50: the one decoration whose gradient ends in it.
Finder get _fade => find.descendant(
  of: _hero,
  matching: find.byWidgetPredicate((w) {
    if (w is! DecoratedBox) return false;
    final decoration = w.decoration;
    if (decoration is! BoxDecoration) return false;
    final gradient = decoration.gradient;
    return gradient is LinearGradient &&
        gradient.colors.last == AppColors.sprout50;
  }),
);

Finder _picture(AppImage image) => find.byWidgetPredicate(
  (w) => w is AppIllustration && w.image.path == image.path,
);

Future<void> _pump(WidgetTester tester, {double width = 428}) =>
    pumpResultsWidget(tester, const ResultsHero(), width: width);

/// What [matrix] makes of the colour [color], as a colour: the 4 by 5 colour
/// matrix of [ColorFilter.matrix] on channels of 0 to 1.
List<double> _apply(List<double> matrix, Color color) {
  final input = [color.r, color.g, color.b, color.a];
  return [
    for (var row = 0; row < 4; row++)
      [
            for (var column = 0; column < 4; column++)
              matrix[row * 5 + column] * input[column],
          ].reduce((a, b) => a + b) +
          matrix[row * 5 + 4] / 255,
  ];
}

void main() {
  group('ResultsHero: the art (spec 132, "Frame 1183")', () {
    testWidgets('is the shared celebration art, 231 tall', (tester) async {
      await _pump(tester);
      expect(
        find.descendant(of: _hero, matching: find.byType(CelebrationHero)),
        findsOneWidget,
      );
      expect(tester.getSize(_hero), const Size(428, 231));
      expect(ResultsHero.height, 231);
    });

    testWidgets('Ollie is the cheering one, where the design puts him', (
      tester,
    ) async {
      await _pump(tester);
      final hero = tester.widget<CelebrationHero>(find.byType(CelebrationHero));
      expect(hero.owl.path, AppImages.playResultsOwl.path);
      expect(hero.owlOffset, const Offset(122.5, 71));
      expect(hero.height, 231);
      // In front of everything else, at the 1 of the 428 frame's edge.
      final owl = tester.getTopLeft(_picture(AppImages.playResultsOwl));
      expect(owl.dx, closeTo(1 + 122.5, 0.5));
      expect(owl.dy, closeTo(71, 0.5));
    });

    testWidgets('has the confetti over the clouds, 768 wide', (tester) async {
      await _pump(tester);
      final confetti = _picture(AppImages.playConfetti);
      expect(confetti, findsOneWidget);
      expect(tester.getSize(confetti).width, closeTo(768, 0.5));
      final origin = tester.getTopLeft(confetti);
      expect(origin.dx, closeTo(1 - 177, 0.5), reason: 'spec: -176');
      expect(origin.dy, closeTo(-47, 0.5));
    });

    testWidgets(
      'has the two clouds again, in Sprout-50, where the hero puts its own',
      (tester) async {
        await _pump(tester);
        expect(
          find.descendant(of: _hero, matching: find.byType(ColorFiltered)),
          findsNWidgets(2),
        );
        final left = tester.getTopLeft(
          _picture(AppImages.createCelebrateCloudLeft).last,
        );
        final right = tester.getTopLeft(
          _picture(AppImages.createCelebrateCloudRight).last,
        );
        expect(left.dx, closeTo(1 + ResultsHero.leftCloudOffset.dx, 0.5));
        expect(left.dy, closeTo(ResultsHero.leftCloudOffset.dy, 0.5));
        expect(right.dx, closeTo(1 + ResultsHero.rightCloudOffset.dx, 0.5));
        expect(right.dy, closeTo(ResultsHero.rightCloudOffset.dy, 0.5));
      },
    );
  });

  group('ResultsHero: the fade to the page', () {
    testWidgets('is the spec\'s: 176 tall from y 132, complete at 0.2837', (
      tester,
    ) async {
      await _pump(tester);
      expect(_fade, findsOneWidget);
      final decoration =
          tester.widget<DecoratedBox>(_fade).decoration as BoxDecoration;
      final gradient = decoration.gradient! as LinearGradient;
      expect(gradient.begin, Alignment.topCenter);
      expect(gradient.end, Alignment.bottomCenter);
      expect(gradient.colors, [
        AppColors.sprout50.withValues(alpha: 0),
        AppColors.sprout50,
      ]);
      expect(gradient.stops, [0, 0.2837]);
      final box = tester.getRect(_fade);
      expect(box.top, closeTo(132, 0.5));
      expect(box.height, closeTo(176, 0.5));
    });

    for (final width in [360.0, 428.0, 600.0]) {
      testWidgets('runs the whole width, at $width', (tester) async {
        await _pump(tester, width: width);
        expect(tester.takeException(), isNull);
        final box = tester.getRect(_fade);
        expect(box.left, closeTo(0, 0.5));
        expect(box.width, closeTo(width, 0.5));
        expect(tester.getSize(_hero), Size(width, 231));
      });
    }

    testWidgets('the art keeps its size and stays centred', (tester) async {
      await _pump(tester, width: 360);
      final owl = tester.getTopLeft(_picture(AppImages.playResultsOwl));
      expect(owl.dx, closeTo((360 - 426) / 2 + 122.5, 0.5));
      await _pump(tester, width: 600);
      final wider = tester.getTopLeft(_picture(AppImages.playResultsOwl));
      expect(wider.dx, closeTo((600 - 426) / 2 + 122.5, 0.5));
    });
  });

  group('ResultsHero.recolorMatrix', () {
    final matrix = ResultsHero.recolorMatrix(
      from: AppColors.plume50,
      to: AppColors.sprout50,
    );

    void expectColor(List<double> actual, Color expected) {
      expect(actual[0], closeTo(expected.r, 1e-9), reason: 'red');
      expect(actual[1], closeTo(expected.g, 1e-9), reason: 'green');
      expect(actual[2], closeTo(expected.b, 1e-9), reason: 'blue');
      expect(actual[3], closeTo(expected.a, 1e-9), reason: 'alpha');
    }

    test('turns the Plume-50 of the cloud art into Sprout-50', () {
      expectColor(_apply(matrix, AppColors.plume50), AppColors.sprout50);
    });

    test('leaves the white of the art white, and the alpha as it is', () {
      expectColor(_apply(matrix, AppColors.white), AppColors.white);
      const half = Color(0x80E6F1F4);
      expect(_apply(matrix, half)[3], closeTo(half.a, 1e-9));
    });

    test('has the shape of a colour matrix', () {
      expect(matrix, hasLength(20));
      // Alpha is left alone.
      expect(matrix.sublist(15), [0, 0, 0, 1, 0]);
      // Colours do not mix.
      for (final i in [1, 2, 3, 5, 7, 8, 10, 11, 13]) {
        expect(matrix[i], 0, reason: 'index $i');
      }
    });

    test('a colour into itself changes nothing', () {
      final same = ResultsHero.recolorMatrix(
        from: AppColors.sage500,
        to: AppColors.sage500,
      );
      expectColor(_apply(same, AppColors.sage500), AppColors.sage500);
      expectColor(_apply(same, AppColors.talon300), AppColors.talon300);
    });

    test('a from that is white leaves its channel alone', () {
      final m = ResultsHero.recolorMatrix(
        from: AppColors.white,
        to: AppColors.sprout50,
      );
      expectColor(_apply(m, AppColors.sprout100), AppColors.sprout100);
    });
  });
}
