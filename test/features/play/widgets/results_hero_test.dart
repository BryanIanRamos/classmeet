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

    testWidgets('sets the hero on the Sprout-50 page, clouds and all', (
      tester,
    ) async {
      await _pump(tester);
      final hero = tester.widget<CelebrationHero>(find.byType(CelebrationHero));
      expect(hero.pageColor, AppColors.sprout50);
      expect(ResultsHero.pageColor, AppColors.sprout50);
      // Each cloud once, recoloured by the hero.
      expect(_picture(AppImages.createCelebrateCloudLeft), findsOneWidget);
      expect(_picture(AppImages.createCelebrateCloudRight), findsOneWidget);
      expect(
        find.descendant(of: _hero, matching: find.byType(ColorFiltered)),
        findsNWidgets(2),
      );
    });
  });

  group('ResultsHero: the fade to the page', () {
    testWidgets('fades to Sprout-50 from y 132 to 182, the page under it', (
      tester,
    ) async {
      await _pump(tester);
      expect(_fade, findsOneWidget);
      final decoration =
          tester.widget<DecoratedBox>(_fade).decoration as BoxDecoration;
      final gradient = decoration.gradient! as LinearGradient;
      expect(gradient.begin, Alignment.topCenter);
      expect(gradient.end, Alignment.bottomCenter);
      expect(gradient.colors.first, AppColors.sprout50.withValues(alpha: 0));
      expect(gradient.colors.last, AppColors.sprout50);
      // Spec "Rectangle 26": 176 tall from y 132, the tint complete at 0.2837
      // of it, so after 50.
      final box = tester.getRect(_fade);
      expect(box.top, closeTo(132, 0.5));
      expect(box.height, closeTo(176 * 0.2837, 0.5));
      final page = find.descendant(
        of: _hero,
        matching: find.byWidgetPredicate(
          (w) => w is ColoredBox && w.color == AppColors.sprout50,
        ),
      );
      expect(page, findsOneWidget);
      expect(tester.getRect(page).top, closeTo(box.bottom, 0.5));
      expect(tester.getRect(page).bottom, closeTo(231, 0.5));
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
}
