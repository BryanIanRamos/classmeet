import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/features/play/presentation/widgets/question_footer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../question_test_helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  group('QuestionFooter (frames 124-126, "Frame 17")', () {
    testWidgets('the button is large and full width, 28 from the edges', (
      tester,
    ) async {
      await pumpQuestionWidget(
        tester,
        QuestionFooter(label: 'Check answer', onPressed: () {}),
        width: 428,
        bottomInset: 24,
      );
      final button = tester.getRect(find.byType(AppButton));
      expect(button.size, const Size(428 - 2 * 28, 48));
      expect(button.left, 28);
      // 12 above, then 12 + the home indicator's 24 + the page's 16 below.
      expect(button.top, 12);
      expect(
        tester.getSize(find.byType(QuestionFooter)),
        const Size(428, 12 + 48 + 12 + 24 + 16),
      );
      expect(find.text('Check answer'), findsOneWidget);
    });

    testWidgets('with no home indicator it is 88 tall', (tester) async {
      await pumpQuestionWidget(
        tester,
        QuestionFooter(label: 'Next question', onPressed: () {}),
        width: 428,
      );
      expect(tester.getSize(find.byType(QuestionFooter)).height, 12 + 48 + 28);
    });

    testWidgets('a tap presses the button; a null callback ignores it', (
      tester,
    ) async {
      var presses = 0;
      await pumpQuestionWidget(
        tester,
        QuestionFooter(label: 'Check answer', onPressed: () => presses++),
        width: 428,
      );
      await tester.tap(find.text('Check answer'));
      expect(presses, 1);
      await pumpQuestionWidget(
        tester,
        const QuestionFooter(label: 'Check answer', onPressed: null),
        width: 428,
      );
      await tester.tap(find.text('Check answer'));
      expect(presses, 1);
      expect(
        tester.widget<AppButton>(find.byType(AppButton)).onPressed,
        isNull,
      );
    });

    testWidgets('a failure puts a notice 8 above the button', (tester) async {
      await pumpQuestionWidget(
        tester,
        QuestionFooter(
          label: 'Check answer',
          onPressed: () {},
          failure: "Couldn't check your answer",
        ),
        width: 428,
        bottomInset: 24,
      );
      expect(find.byType(AppAlert), findsOneWidget);
      expect(find.text("Couldn't check your answer"), findsOneWidget);
      expect(find.text(QuestionFooter.failureMessage), findsOneWidget);
      final alert = tester.widget<AppAlert>(find.byType(AppAlert));
      expect(alert.tone, AppAlertTone.error);
      expect(alert.icon, AppIcons.circleX);
      final alertRect = tester.getRect(find.byType(AppAlert));
      final button = tester.getRect(find.byType(AppButton));
      expect(button.top - alertRect.bottom, 8);
      expect(alertRect.left, 28);
      expect(alertRect.right, 428 - 28);
      expect(alertRect.top, 12);
    });

    testWidgets('no failure, no notice', (tester) async {
      await pumpQuestionWidget(
        tester,
        QuestionFooter(label: 'Check answer', onPressed: () {}),
        width: 428,
      );
      expect(find.byType(AppAlert), findsNothing);
    });

    testWidgets('a long label and a notice fit a small screen at x1.3', (
      tester,
    ) async {
      await pumpQuestionWidget(
        tester,
        QuestionFooter(
          label: 'Reveal answer & comments',
          onPressed: () {},
          failure: "Couldn't finish the quiz",
        ),
        width: 296,
        textScale: questionLargeText,
        bottomInset: 24,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
