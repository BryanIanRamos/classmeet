import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/assets/app_images.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_semantic_colors.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/display/app_illustration.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_continue_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import 'play_hub_widget_helpers.dart';

const _quiz = Quiz(
  id: 'intro-computing',
  title: 'Intro to Computing Quiz',
  classCode: 'ITE13',
  questionCount: 20,
  difficulty: Difficulty.mixed,
);

final _banner = find.byType(PlayHubContinueBanner);
final _playNow = find.widgetWithText(TextButton, 'Play now');
final _gamepad = find.byKey(const ValueKey('play-hub-gamepad'));

Rect _in(WidgetTester tester, Finder finder) => rectIn(tester, _banner, finder);

final _white60 = AppSemanticColors.light.textSecondaryWhite;

Future<void> _pump(
  WidgetTester tester, {
  Quiz quiz = _quiz,
  VoidCallback? onPlay,
  double width = designWidth,
  double textScale = 1,
  AppImage? art,
}) => pumpHubWidget(
  tester,
  PlayHubContinueBanner(quiz: quiz, onPlay: onPlay, art: art),
  width: width,
  textScale: textScale,
);

/// The background the button paints in [states].
Color? _background(WidgetTester tester, Set<WidgetState> states) =>
    tester.widget<TextButton>(_playNow).style!.backgroundColor!.resolve(states);

void main() {
  setUpAll(loadAppFonts);

  group('PlayHubContinueBanner: the design (frame 122, "Frame 1184")', () {
    testWidgets('394x178: Plume-500, a Plume-300 border, radius 16', (
      tester,
    ) async {
      await _pump(tester, onPlay: () {});

      expect(tester.getSize(_banner), const Size(designWidth, 178));
      final decoration = cardDecoration(tester);
      expect(decoration.color, AppColors.plume500);
      expect(borderColorOf(decoration), AppColors.plume300);
      expect(decoration.borderRadius, BorderRadius.circular(16));
    });

    testWidgets('three text lines, 4 apart, 17 from the top and left', (
      tester,
    ) async {
      await _pump(tester, onPlay: () {});

      final overline = _in(tester, find.text('READY FOR A CHALLENGE?'));
      final title = _in(tester, find.text('Continue your quiz'));
      final details = _in(
        tester,
        find.text('Intro to Computing Quiz · 20 questions'),
      );
      expect(overline.topLeft, const Offset(17, 17));
      expect(overline.height, 20);
      expect(title.topLeft, const Offset(17, 41));
      expect(title.height, 28);
      expect(details.topLeft, const Offset(17, 73));
      expect(details.height, 16);
    });

    testWidgets('the type and colours: B3 and C1 at 60 % white, S1 white', (
      tester,
    ) async {
      await _pump(tester, onPlay: () {});

      final overline = styleOf(tester, 'READY FOR A CHALLENGE?');
      expect(overline.fontSize, AppTypography.b3.fontSize);
      expect(overline.color, _white60);
      final title = styleOf(tester, 'Continue your quiz');
      expect(title.fontSize, AppTypography.s1.fontSize);
      expect(title.fontWeight, AppTypography.s1.fontWeight);
      expect(title.color, AppColors.white);
      final details = styleOf(tester, 'Intro to Computing Quiz · 20 questions');
      expect(details.fontSize, AppTypography.c1.fontSize);
      expect(details.color, _white60);
      // 60 % white is 0x99.
      expect(_white60.a, closeTo(0.6, 0.01));
    });

    testWidgets('the gamepad button: 40, Sage-50, radius 8, a Plume icon', (
      tester,
    ) async {
      await _pump(tester, onPlay: () {});

      final button = _in(tester, _gamepad);
      expect(button.size, const Size(40, 40));
      // At the end of the row, 17 from the right, centred on the 72 tall text.
      expect(button.right, designWidth - 17);
      expect(button.center.dy, 17 + 36);
      final box = tester.widget<DecoratedBox>(
        find.descendant(of: _gamepad, matching: find.byType(DecoratedBox)),
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.sage50);
      expect(decoration.borderRadius, BorderRadius.circular(8));
      final icon = tester.widget<Icon>(find.byIcon(AppIcons.gamepad2));
      expect(icon.size, 24);
      expect(icon.color, AppColors.plume500);
    });

    testWidgets('"Play now": 360x48 pill, Plume-50 with a Plume-500 label', (
      tester,
    ) async {
      await _pump(tester, onPlay: () {});

      // 24 under the text row (72 tall, from 17).
      final button = _in(tester, _playNow);
      expect(button, const Offset(17, 113) & const Size(360, 48));
      expect(_background(tester, {}), AppColors.plume50);
      final style = tester.widget<TextButton>(_playNow).style!;
      final label = style.textStyle!.resolve({})!;
      expect(label.fontSize, AppTypography.buttonLarge.fontSize);
      expect(label.fontWeight, AppTypography.buttonLarge.fontWeight);
      expect(style.foregroundColor!.resolve({}), AppColors.plume500);
      final shape = style.shape!.resolve({}) as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(32));
      // The button ends 17 above the card's bottom.
      expect(button.bottom, 178 - 17);
    });

    testWidgets('hovered or pressed "Play now" takes Plume-100', (
      tester,
    ) async {
      await _pump(tester, onPlay: () {});

      for (final state in [WidgetState.hovered, WidgetState.pressed]) {
        expect(
          _background(tester, {state}),
          AppColors.plume100,
          reason: '$state',
        );
      }
    });

    testWidgets('focused "Play now" shows the Plume focus ring', (
      tester,
    ) async {
      await _pump(tester, onPlay: () {});

      final side = tester.widget<TextButton>(_playNow).style!.side!.resolve({
        WidgetState.focused,
      })!;
      expect(side.color, AppColors.plume300);
      expect(side.width, 3);
    });
  });

  group('PlayHubContinueBanner: what it says and does', () {
    testWidgets('the details name the quiz and its size', (tester) async {
      await _pump(
        tester,
        quiz: _quiz.copyWith(title: 'Binary basics', questionCount: 1),
        onPlay: () {},
      );

      expect(find.text('Binary basics · 1 question'), findsOneWidget);
      expect(
        PlayHubContinueBanner.detailsOf(_quiz),
        'Intro to Computing Quiz · 20 questions',
      );
    });

    testWidgets('both buttons call onPlay', (tester) async {
      var plays = 0;
      await _pump(tester, onPlay: () => plays++);

      await tester.tap(_playNow);
      expect(plays, 1);
      await tester.tap(_gamepad);
      expect(plays, 2);
      // The card around them takes no tap.
      await tester.tap(find.text('Continue your quiz'));
      expect(plays, 2);
    });

    testWidgets(
      'without onPlay "Play now" is disabled, grey, and ignores taps',
      (tester) async {
        await _pump(tester);

        expect(tester.widget<TextButton>(_playNow).onPressed, isNull);
        expect(_background(tester, {WidgetState.disabled}), AppColors.grey200);
        final style = tester.widget<TextButton>(_playNow).style!;
        expect(
          style.foregroundColor!.resolve({WidgetState.disabled}),
          AppSemanticColors.light.textGrey,
        );
        await tester.tap(_gamepad); // does nothing, throws nothing
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a screen reader gets the heading and one "Play now" button', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, onPlay: () {});

      expect(
        tester.getSemantics(find.text('Continue your quiz')),
        matchesSemantics(label: 'Continue your quiz', isHeader: true),
      );
      expect(
        tester.getSemantics(_playNow),
        isSemantics(label: 'Play now', isButton: true, hasTapAction: true),
      );
      expect(find.bySemanticsLabel('Play now'), findsOneWidget);
      // The gamepad button repeats it and stays out of the tree.
      expect(
        find.ancestor(of: _gamepad, matching: find.byType(ExcludeSemantics)),
        findsOneWidget,
      );
      semantics.dispose();
    });
  });

  group('PlayHubContinueBanner: other sizes and art', () {
    testWidgets('the smallest phone fits', (tester) async {
      await _pump(tester, onPlay: () {}, width: narrowWidth);

      expect(tester.takeException(), isNull);
      expect(tester.getSize(_banner), const Size(narrowWidth, 178));
      expect(_in(tester, _playNow).width, narrowWidth - 34);
    });

    testWidgets('large text on the smallest phone grows without overflow', (
      tester,
    ) async {
      await _pump(
        tester,
        onPlay: () {},
        width: narrowWidth,
        textScale: largeText,
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(_banner).height, greaterThan(178));
      // The gamepad button keeps its size and its place at the end.
      final button = _in(tester, _gamepad);
      expect(button.size, const Size(40, 40));
      expect(button.right, narrowWidth - 17);
    });

    testWidgets('a long quiz title takes two lines and an ellipsis', (
      tester,
    ) async {
      await _pump(
        tester,
        quiz: _quiz.copyWith(
          title:
              'The complete introduction to computing, programming and '
              'everything else a first-year student needs to know about it',
        ),
        onPlay: () {},
        width: narrowWidth,
      );

      expect(tester.takeException(), isNull);
      final details = tester.widgetList<Text>(
        find.textContaining('The complete introduction'),
      );
      expect(details.single.maxLines, 2);
      expect(details.single.overflow, TextOverflow.ellipsis);
    });

    testWidgets('shows the art behind the content when given', (tester) async {
      await _pump(tester, onPlay: () {});
      expect(find.byType(AppIllustration), findsNothing);

      await _pump(tester, onPlay: () {}, art: AppImages.playResultsOwl);
      expect(find.byType(AppIllustration), findsOneWidget);
    });
  });
}
