import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/features/play/presentation/widgets/question_footer.dart';
import 'package:classmeet/features/play/presentation/widgets/question_out_of_hearts_sheet.dart';
import 'package:classmeet/features/play/presentation/widgets/wrong_answer_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../question_test_helpers.dart';

/// The sheet's calls, in order: "try again" or "reveal", with the checkbox.
typedef _Calls = List<(String, bool)>;

Future<_Calls> _pump(
  WidgetTester tester, {
  String answer = 'Monitor',
  bool busy = false,
  bool failed = false,
  double width = 428,
  double textScale = 1,
}) async {
  final calls = <(String, bool)>[];
  await pumpQuestionWidget(
    tester,
    WrongAnswerSheet(
      answer: answer,
      busy: busy,
      failed: failed,
      onTryAgain: (dontAsk) => calls.add(('try again', dontAsk)),
      onReveal: (dontAsk) => calls.add(('reveal', dontAsk)),
    ),
    width: width,
    textScale: textScale,
    // The home indicator of the design.
    bottomInset: 24,
  );
  return calls;
}

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

TextStyle _style(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style!;

final _box = find.byKey(const ValueKey('dont-ask-again-box'));
final _row = find.byKey(const ValueKey('dont-ask-again'));

BoxDecoration _boxDecoration(WidgetTester tester) =>
    tester.widget<Container>(_box).decoration! as BoxDecoration;

void main() {
  setUpAll(loadAppFonts);

  group('WrongAnswerSheet (frame 129)', () {
    testWidgets('is as tall as the design: 472, its 473 less the stroke', (
      tester,
    ) async {
      await _pump(tester);
      expect(
        tester.getSize(find.byType(WrongAnswerSheet)),
        const Size(428, 472),
      );
    });

    testWidgets('lays out the heading, the answer and the choice', (
      tester,
    ) async {
      await _pump(tester);
      // The grabber: 74 by 3, centred in its 24 row under 12 of padding.
      final grabber = _rect(
        tester,
        find.byKey(const ValueKey('sheet-grabber')),
      );
      expect(grabber.size, const Size(74, 3));
      expect(grabber.center, const Offset(214, 12 + 12));

      // The heading: a 24 icon, 10 before the title and its grey line.
      final icon = _rect(tester, find.byIcon(AppIcons.lightbulb));
      expect(icon.size, const Size(24, 24));
      expect(icon.left, 28);
      final title = _rect(tester, find.text('Not quite!'));
      expect(title.left, 28 + 24 + 10);
      expect(title.top, 12 + 24 + 12);
      expect(title.height, 28);
      final subtitle = _rect(
        tester,
        find.text('Every mistake is a chance to learn.'),
      );
      expect(subtitle.top, title.bottom);
      expect(subtitle.height, 14);
      expect(icon.center.dy, closeTo((title.top + subtitle.bottom) / 2, 0.5));

      // "Your answer": 372 by 62 (12 inside), 12 under the heading.
      final tile = _rect(
        tester,
        find
            .ancestor(
              of: find.text('YOUR ANSWER'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(tile.size, const Size(428 - 2 * 28, 62));
      expect(tile.left, 28);
      expect(tile.top, subtitle.bottom + 12);
      expect(
        _rect(tester, find.text('YOUR ANSWER')).topLeft,
        tile.topLeft + const Offset(12, 12),
      );
      expect(_rect(tester, find.text('Monitor')).height, 24);

      // The question under it: two lines of C1.
      final prompt = _rect(tester, find.text(WrongAnswerSheet.prompt));
      expect(prompt.top, tile.bottom + 12);
      expect(prompt.left, 28);
      expect(prompt.height, 32);
    });

    testWidgets('the buttons and the checkbox follow the spec', (tester) async {
      await _pump(tester);
      final tryAgain = _rect(tester, button('Try again'));
      final reveal = _rect(tester, button('Reveal answer & comments'));
      expect(tryAgain.size, const Size(428 - 2 * 24, 48));
      expect(tryAgain.left, 24);
      expect(tryAgain.top, 12 + 24 + 12 + 160 + 16 + 12);
      expect(reveal.top - tryAgain.bottom, 12);
      expect(reveal.size, tryAgain.size);

      final box = _rect(tester, _box);
      expect(box.size, const Size(24, 24));
      expect(box.left, 24);
      expect(box.top - reveal.bottom, 16);
      final label = _rect(tester, find.text(WrongAnswerSheet.dontAskLabel));
      expect(label.left - box.right, 8);
      expect(label.center.dy, closeTo(box.center.dy, 0.5));
      final note = _rect(tester, find.text(WrongAnswerSheet.dontAskNote));
      expect(note.top - box.bottom, 8);
      expect(note.left, 24);
      // 12 + 16 + 12 and the home indicator below it.
      expect(note.bottom + 12 + 16 + 12 + 24, 472);
    });

    testWidgets('colours and type follow the spec', (tester) async {
      await _pump(tester);
      expect(
        tester.widget<Icon>(find.byIcon(AppIcons.lightbulb)).color,
        AppColors.talon500,
      );
      expect(_style(tester, 'Not quite!').color, AppColors.grey900);
      expect(_style(tester, 'Not quite!').fontSize, AppTypography.s1.fontSize);
      final subtitle = _style(tester, 'Every mistake is a chance to learn.');
      expect(subtitle.color, AppColors.grey500);
      expect(subtitle.fontSize, AppTypography.c3.fontSize);
      expect(_style(tester, 'YOUR ANSWER').color, AppColors.talon900);
      expect(_style(tester, 'YOUR ANSWER').fontSize, AppTypography.c3.fontSize);
      expect(_style(tester, 'Monitor').color, AppColors.grey900);
      expect(_style(tester, 'Monitor').fontSize, AppTypography.b2.fontSize);
      expect(_style(tester, WrongAnswerSheet.prompt).color, AppColors.grey900);
      expect(
        _style(tester, WrongAnswerSheet.prompt).fontSize,
        AppTypography.c1.fontSize,
      );

      final tile = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.text('YOUR ANSWER'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = tile.decoration as BoxDecoration;
      expect(decoration.color, AppColors.talon50);
      expect(decoration.borderRadius, BorderRadius.circular(16));
    });

    testWidgets('Try again is filled Sage, Reveal an outline in grey', (
      tester,
    ) async {
      await _pump(tester);
      final tryAgain = tester.widget<AppButton>(button('Try again'));
      final reveal = tester.widget<AppButton>(
        button('Reveal answer & comments'),
      );
      expect(tryAgain.style, AppButtonStyle.filled);
      expect(tryAgain.tone, AppButtonTone.sage);
      expect(tryAgain.size, AppButtonSize.large);
      expect(tryAgain.expand, isTrue);
      expect(reveal.style, AppButtonStyle.outline);
      expect(reveal.tone, AppButtonTone.neutral);
      expect(reveal.size, AppButtonSize.large);
      expect(reveal.expand, isTrue);
    });

    testWidgets('shows what was answered, however long', (tester) async {
      await _pump(
        tester,
        answer: 'A very long answer that needs more than one line to be read',
        width: 296,
        textScale: questionLargeText,
      );
      expect(
        find.text(
          'A very long answer that needs more than one line to be read',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('the choice', () {
    testWidgets('Try again and Reveal pass on the unticked checkbox', (
      tester,
    ) async {
      final calls = await _pump(tester);
      await tester.tap(button('Try again'));
      await tester.tap(button('Reveal answer & comments'));
      expect(calls, [('try again', false), ('reveal', false)]);
    });

    testWidgets('a ticked checkbox is passed on by both', (tester) async {
      final calls = await _pump(tester);
      await tester.tap(_row);
      await tester.pump();
      await tester.tap(button('Try again'));
      await tester.tap(button('Reveal answer & comments'));
      expect(calls, [('try again', true), ('reveal', true)]);
    });

    testWidgets('the label and the box both toggle it, and it unticks', (
      tester,
    ) async {
      final calls = await _pump(tester);
      await tester.tap(find.text(WrongAnswerSheet.dontAskLabel));
      await tester.pump();
      expect(_boxDecoration(tester).color, AppColors.sage500);
      await tester.tap(_box);
      await tester.pump();
      expect(_boxDecoration(tester).color, isNull);
      await tester.tap(_box);
      await tester.pump();
      await tester.tap(button('Reveal answer & comments'));
      expect(calls.single, ('reveal', true));
    });

    testWidgets('the unticked box is the grey one of the design', (
      tester,
    ) async {
      await _pump(tester);
      final decoration = _boxDecoration(tester);
      expect(decoration.color, isNull);
      expect(decoration.borderRadius, BorderRadius.circular(8));
      final border = decoration.border! as Border;
      expect(border.top.color, AppColors.grey300);
      expect(border.top.width, 1.5);
      expect(find.byIcon(AppIcons.check), findsNothing);
      expect(
        _style(tester, WrongAnswerSheet.dontAskLabel).color,
        AppColors.grey400,
      );
      expect(
        _style(tester, WrongAnswerSheet.dontAskLabel).fontSize,
        AppTypography.b3.fontSize,
      );
      expect(
        _style(tester, WrongAnswerSheet.dontAskNote).color,
        AppColors.grey400,
      );
      expect(
        _style(tester, WrongAnswerSheet.dontAskNote).fontSize,
        AppTypography.c1.fontSize,
      );
    });

    testWidgets('ticked it is the Selected checkbox: Sage with a white check', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(_row);
      await tester.pump();
      final decoration = _boxDecoration(tester);
      expect(decoration.color, AppColors.sage500);
      expect((decoration.border! as Border).top.color, AppColors.sage500);
      final check = tester.widget<Icon>(find.byIcon(AppIcons.check));
      expect(check.color, AppColors.white);
      expect(check.size, 20);
      expect(tester.getSize(_box), const Size(24, 24), reason: 'no shift');
    });

    testWidgets('screen readers hear a checkbox that is ticked or not', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester);
      expect(
        tester.getSemantics(_row),
        isSemantics(
          label: WrongAnswerSheet.dontAskLabel,
          hasCheckedState: true,
          isChecked: false,
          hasTapAction: true,
        ),
      );
      await tester.tap(_row);
      await tester.pump();
      expect(
        tester.getSemantics(_row),
        isSemantics(
          label: WrongAnswerSheet.dontAskLabel,
          hasCheckedState: true,
          isChecked: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('the heading is a header for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester);
      expect(
        tester
            .getSemantics(find.text('Not quite!'))
            .getSemanticsData()
            .flagsCollection
            .isHeader,
        isTrue,
      );
      handle.dispose();
    });
  });

  group('while it saves, and when saving fails', () {
    testWidgets('busy: both buttons wait and ignore taps', (tester) async {
      final calls = await _pump(tester, busy: true);
      expect(tester.widget<AppButton>(button('Try again')).onPressed, isNull);
      expect(
        tester.widget<AppButton>(button('Reveal answer & comments')).onPressed,
        isNull,
      );
      await tester.tap(button('Try again'), warnIfMissed: false);
      await tester.tap(button('Reveal answer & comments'), warnIfMissed: false);
      expect(calls, isEmpty);
    });

    testWidgets('not busy: both buttons work', (tester) async {
      await _pump(tester);
      expect(
        tester.widget<AppButton>(button('Try again')).onPressed,
        isNotNull,
      );
      expect(
        tester.widget<AppButton>(button('Reveal answer & comments')).onPressed,
        isNotNull,
      );
    });

    testWidgets('failed: an error notice sits 12 above the buttons', (
      tester,
    ) async {
      await _pump(tester, failed: true);
      expect(find.byType(AppAlert), findsOneWidget);
      expect(find.text(WrongAnswerSheet.failedTitle), findsOneWidget);
      expect(find.text(QuestionFooter.failureMessage), findsOneWidget);
      final alert = tester.widget<AppAlert>(find.byType(AppAlert));
      expect(alert.tone, AppAlertTone.error);
      expect(
        _rect(tester, button('Try again')).top -
            _rect(tester, find.byType(AppAlert)).bottom,
        12,
      );
      // The buttons still work, so the same one tries again.
      expect(
        tester.widget<AppButton>(button('Try again')).onPressed,
        isNotNull,
      );
    });

    testWidgets('not failed: no notice', (tester) async {
      await _pump(tester);
      expect(find.byType(AppAlert), findsNothing);
    });

    testWidgets('the ticked box survives a rebuild while it saves', (
      tester,
    ) async {
      final calls = <(String, bool)>[];
      Future<void> pump({required bool busy}) => pumpQuestionWidget(
        tester,
        WrongAnswerSheet(
          answer: 'Monitor',
          busy: busy,
          onTryAgain: (dontAsk) => calls.add(('try again', dontAsk)),
          onReveal: (dontAsk) => calls.add(('reveal', dontAsk)),
        ),
        width: 428,
      );
      await pump(busy: false);
      await tester.tap(_row);
      await tester.pump();
      await pump(busy: true);
      await pump(busy: false);
      expect(_boxDecoration(tester).color, AppColors.sage500);
      await tester.tap(button('Reveal answer & comments'));
      expect(calls.single, ('reveal', true));
    });
  });

  group('small screens', () {
    for (final (width, scale) in const [
      (360.0, 1.0),
      (360.0, questionLargeText),
      (296.0, questionLargeText),
    ]) {
      testWidgets('no overflow at $width wide, text x$scale', (tester) async {
        await _pump(
          tester,
          answer: 'An answer that is long enough to take a few lines',
          failed: true,
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        // The buttons stay on screen: the content scrolls, not the footer.
        expect(
          _rect(tester, button('Reveal answer & comments')).bottom,
          lessThanOrEqualTo(600),
        );
      });
    }
  });

  group('OutOfHeartsSheet (GAP-18)', () {
    Future<List<String>> pumpOut(
      WidgetTester tester, {
      bool busy = false,
      bool failed = false,
      double width = 428,
      double textScale = 1,
    }) async {
      final calls = <String>[];
      await pumpQuestionWidget(
        tester,
        OutOfHeartsSheet(
          busy: busy,
          failed: failed,
          onContinue: () => calls.add('continue'),
        ),
        width: width,
        textScale: textScale,
        bottomInset: 24,
      );
      return calls;
    }

    testWidgets('says the run is over, and offers the results', (tester) async {
      final calls = await pumpOut(tester);
      expect(find.text('Out of hearts'), findsOneWidget);
      expect(find.text(OutOfHeartsSheet.subtitle), findsOneWidget);
      expect(find.text(OutOfHeartsSheet.message), findsOneWidget);
      expect(find.byKey(const ValueKey('sheet-grabber')), findsNothing);
      final heart = tester.widget<Icon>(find.byIcon(AppIcons.heart));
      expect(heart.size, 24);
      expect(heart.color, AppColors.ember300);
      await tester.tap(button('See results'));
      expect(calls, ['continue']);
    });

    testWidgets('is a heading for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpOut(tester);
      expect(
        tester
            .getSemantics(find.text('Out of hearts'))
            .getSemanticsData()
            .flagsCollection
            .isHeader,
        isTrue,
      );
      handle.dispose();
    });

    testWidgets('busy: the button waits', (tester) async {
      final calls = await pumpOut(tester, busy: true);
      expect(tester.widget<AppButton>(button('See results')).onPressed, isNull);
      await tester.tap(button('See results'), warnIfMissed: false);
      expect(calls, isEmpty);
    });

    testWidgets('failed: a notice above the button that still works', (
      tester,
    ) async {
      await pumpOut(tester, failed: true);
      expect(find.text(OutOfHeartsSheet.failedTitle), findsOneWidget);
      expect(find.byType(AppAlert), findsOneWidget);
      expect(
        tester.widget<AppButton>(button('See results')).onPressed,
        isNotNull,
      );
      expect(
        _rect(tester, button('See results')).top,
        greaterThan(_rect(tester, find.byType(AppAlert)).bottom),
      );
    });

    testWidgets('no overflow on a small screen at x1.3', (tester) async {
      await pumpOut(
        tester,
        failed: true,
        width: 296,
        textScale: questionLargeText,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
