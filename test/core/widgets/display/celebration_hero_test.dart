import 'package:classmeet/core/assets/app_images.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/display/app_illustration.dart';
import 'package:classmeet/core/widgets/display/celebration_hero.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester,
  double width, {
  Widget? overlay,
  Color pageColor = AppColors.plume50,
}) async {
  await tester.binding.setSurfaceSize(Size(width, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: CelebrationHero(
            owl: AppImages.createReadyOwl,
            owlOffset: const Offset(120, 55),
            pageColor: pageColor,
            overlay: overlay,
          ),
        ),
      ),
    ),
  );
}

Finder _image(AppImage image) =>
    find.byWidgetPredicate((w) => w is AppIllustration && w.image == image);

/// The fade: the one decoration with a linear gradient.
LinearGradient _fade(WidgetTester tester) => tester
    .widgetList<DecoratedBox>(find.byType(DecoratedBox))
    .map((box) => box.decoration)
    .whereType<BoxDecoration>()
    .map((decoration) => decoration.gradient)
    .whereType<LinearGradient>()
    .single;

/// The colours of the plain boxes in the hero (the page under the fade).
Iterable<Color> _boxColors(WidgetTester tester) => tester
    .widgetList<ColoredBox>(
      find.descendant(
        of: find.byType(CelebrationHero),
        matching: find.byType(ColoredBox),
      ),
    )
    .map((box) => box.color);

/// What [matrix] makes of [color]: the 4 by 5 colour matrix of
/// [ColorFilter.matrix] on channels of 0 to 1.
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
  testWidgets('the art keeps its size and stays centred', (tester) async {
    await _pump(tester, 428);
    expect(tester.getSize(find.byType(CelebrationHero)), const Size(428, 235));
    expect(
      tester.getTopLeft(_image(AppImages.createReadyOwl)),
      const Offset(121, 55),
    );
    expect(
      tester.getTopLeft(_image(AppImages.createCelebrateCloudLeft)),
      const Offset(-85, 79),
    );
    expect(
      tester.getTopLeft(_image(AppImages.createCelebrateCloudRight)),
      const Offset(260.5, 101),
    );
  });

  for (final width in [320.0, 360.0, 600.0]) {
    testWidgets('fits $width wide', (tester) async {
      await _pump(tester, width);
      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(_image(AppImages.createReadyOwl)).dx,
        (width - 426) / 2 + 120,
      );
    });
  }

  testWidgets('the overlay covers the art, under Ollie', (tester) async {
    await _pump(tester, 360, overlay: const SizedBox(key: ValueKey('overlay')));
    final rect = tester.getRect(find.byKey(const ValueKey('overlay')));
    expect(rect, const Rect.fromLTWH(-33, 0, 426, 235));
  });

  testWidgets('is hidden from screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, 428);
    expect(find.bySemanticsLabel(RegExp('.+')), findsNothing);
    handle.dispose();
  });

  group('the page colour', () {
    testWidgets('Plume-50 by default: the clouds as drawn, the fade and the '
        'page in Plume-50', (tester) async {
      await _pump(tester, 428);
      expect(find.byType(ColorFiltered), findsNothing);
      expect(_fade(tester).colors.last, AppColors.plume50);
      expect(_boxColors(tester), contains(AppColors.plume50));
    });

    testWidgets('another colour recolours the clouds, the fade and the page', (
      tester,
    ) async {
      await _pump(tester, 428, pageColor: AppColors.sprout50);
      // Both clouds, where they were.
      expect(find.byType(ColorFiltered), findsNWidgets(2));
      expect(
        tester.getTopLeft(_image(AppImages.createCelebrateCloudLeft)),
        const Offset(-85, 79),
      );
      expect(_fade(tester).colors.last, AppColors.sprout50);
      expect(_boxColors(tester), contains(AppColors.sprout50));
      expect(_boxColors(tester), isNot(contains(AppColors.plume50)));
    });
  });

  group('CelebrationHero.recolorMatrix', () {
    final matrix = CelebrationHero.recolorMatrix(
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
      final half = AppColors.plume50.withValues(alpha: 0.5);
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
      final same = CelebrationHero.recolorMatrix(
        from: AppColors.sage500,
        to: AppColors.sage500,
      );
      expectColor(_apply(same, AppColors.sage500), AppColors.sage500);
      expectColor(_apply(same, AppColors.talon300), AppColors.talon300);
    });

    test('a from that is white leaves its channel alone', () {
      final m = CelebrationHero.recolorMatrix(
        from: AppColors.white,
        to: AppColors.sprout50,
      );
      expectColor(_apply(m, AppColors.sprout100), AppColors.sprout100);
    });
  });
}
