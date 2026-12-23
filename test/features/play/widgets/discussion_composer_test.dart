import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/inputs/app_text_field.dart';
import 'package:classmeet/features/play/presentation/widgets/discussion_composer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../question_test_helpers.dart';

/// Pumps the composer [width] wide, and returns its controller and focus node.
/// [sends] gets 'send' at each call of `onSend`, with the text then in the
/// field.
Future<(TextEditingController, FocusNode)> _pump(
  WidgetTester tester, {
  List<String>? sends,
  bool busy = false,
  bool enabled = true,
  double width = 376,
  double textScale = 1,
  String text = '',
}) async {
  final controller = TextEditingController(text: text);
  final focus = FocusNode();
  addTearDown(controller.dispose);
  addTearDown(focus.dispose);
  await pumpQuestionWidget(
    tester,
    DiscussionComposer(
      controller: controller,
      focusNode: focus,
      busy: busy,
      enabled: enabled,
      onSend: () => sends?.add(controller.text),
    ),
    width: width,
    textScale: textScale,
  );
  return (controller, focus);
}

Finder get _send => find.byKey(DiscussionComposer.sendKey);

bool _sendOn(WidgetTester tester) =>
    tester.widget<TextButton>(_send).onPressed != null;

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

void main() {
  setUpAll(loadAppFonts);

  group('DiscussionComposer (frame 128, "Frame 15")', () {
    testWidgets('is a 40 tall input and a 40 square button 12 apart, and the '
        'note 8 under', (tester) async {
      await _pump(tester);
      final input = _rect(tester, find.byKey(AppTextField.boxKey));
      final send = _rect(tester, _send);
      expect(input.height, 40);
      expect(input.left, 0);
      expect(send.size, const Size(40, 40));
      expect(send.left - input.right, 12);
      expect(send.right, 376);
      expect(send.center.dy, input.center.dy);
      // 336 for the input in the design's 388: the rest is the input's.
      expect(input.width, 376 - 12 - 40);
      final note = _rect(tester, find.text(DiscussionComposer.note));
      expect(note.top, input.bottom + 8);
      expect(note.left, 0);
      expect(
        tester.getSize(find.byType(DiscussionComposer)).height,
        40 + 8 + 14,
        reason: 'the note takes one line at this width',
      );
    });

    testWidgets('the note takes two lines where it must, and the composer '
        'grows with it', (tester) async {
      await _pump(tester, width: 250);
      expect(
        tester.getSize(find.byType(DiscussionComposer)).height,
        40 + 8 + 14 * 2,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the placeholder and the note are the design\'s words', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.text('Share a helpful explanation...'), findsOneWidget);
      expect(
        find.text(
          'Be kind and explain why. Comments are visible to other students.',
        ),
        findsOneWidget,
      );
      final note = tester.widget<Text>(find.text(DiscussionComposer.note));
      expect(note.style!.color, AppColors.grey400);
      expect(note.style!.fontSize, AppTypography.c3.fontSize);
    });

    testWidgets('the input is the core one, Medium, outline', (tester) async {
      await _pump(tester);
      final field = tester.widget<AppTextField>(find.byType(AppTextField));
      expect(field.size, AppTextFieldSize.medium);
      expect(field.style, AppTextFieldStyle.outline);
      expect(field.placeholder, DiscussionComposer.placeholder);
      expect(field.textInputAction, TextInputAction.send);
      expect(field.textCapitalization, TextCapitalization.sentences);
    });

    testWidgets('the send button is Sage with a white 24 icon and radius 8', (
      tester,
    ) async {
      await _pump(tester, text: 'Hello');
      final style = tester.widget<TextButton>(_send).style!;
      expect(style.backgroundColor!.resolve({}), AppColors.sage500);
      expect(style.foregroundColor!.resolve({}), AppColors.white);
      expect(style.minimumSize!.resolve({}), const Size.square(40));
      expect(style.maximumSize!.resolve({}), const Size.square(40));
      expect(
        (style.shape!.resolve({}) as RoundedRectangleBorder).borderRadius,
        BorderRadius.circular(DiscussionComposer.buttonRadius),
      );
      expect(DiscussionComposer.buttonRadius, 8);
      expect(style.iconSize!.resolve({}), 24);
      expect(find.byIcon(AppIcons.sendHorizontal), findsOneWidget);
    });

    testWidgets('the button is Sage with nothing typed too, as the design '
        'draws it', (tester) async {
      await _pump(tester);
      expect(_sendOn(tester), isTrue);
      final style = tester.widget<TextButton>(_send).style!;
      expect(style.backgroundColor!.resolve({}), AppColors.sage500);
      expect(style.foregroundColor!.resolve({}), AppColors.white);
    });

    testWidgets('the button does not depend on the text', (tester) async {
      final (controller, _) = await _pump(tester);
      for (final text in ['   ', 'Hello', '']) {
        controller.text = text;
        await tester.pump();
        expect(_sendOn(tester), isTrue, reason: '"$text"');
      }
    });

    testWidgets('the button and the keyboard call onSend with the text', (
      tester,
    ) async {
      final sends = <String>[];
      await _pump(tester, sends: sends);
      await tester.enterText(find.byType(EditableText), 'Hello');
      await tester.pump();
      await tester.tap(_send);
      expect(sends, ['Hello']);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      expect(sends, ['Hello', 'Hello']);
    });

    testWidgets('a tap with nothing typed calls onSend all the same: the '
        'owner ignores an empty comment', (tester) async {
      final sends = <String>[];
      await _pump(tester, sends: sends);
      await tester.tap(_send);
      expect(sends, ['']);
    });

    testWidgets('while busy the button waits and shows a loader', (
      tester,
    ) async {
      final sends = <String>[];
      await _pump(tester, sends: sends, busy: true, text: 'Hello');
      expect(_sendOn(tester), isFalse);
      expect(find.byType(AppLoader), findsOneWidget);
      expect(find.byIcon(AppIcons.sendHorizontal), findsNothing);
      expect(
        tester.widget<AppLoader>(find.byType(AppLoader)).size,
        AppLoaderSize.tiny,
      );
      await tester.tap(_send);
      expect(sends, isEmpty);
      expect(tester.getSize(_send), const Size(40, 40));
    });

    testWidgets('the field stays usable while busy', (tester) async {
      final (controller, _) = await _pump(tester, busy: true, text: 'Hello');
      await tester.enterText(find.byType(EditableText), 'Hello again');
      expect(controller.text, 'Hello again');
    });

    testWidgets('not enabled keeps the button off, whatever is typed', (
      tester,
    ) async {
      await _pump(tester, enabled: false, text: 'Hello');
      expect(_sendOn(tester), isFalse);
    });

    testWidgets('the button is a labelled button for screen readers', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, text: 'Hello');
      expect(
        tester.getSemantics(_send),
        isSemantics(
          label: DiscussionComposer.sendLabel,
          isButton: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    for (final (width, scale) in const [
      (304.0, 1.0),
      (304.0, questionLargeText),
      (150.0, questionLargeText),
    ]) {
      testWidgets('no overflow at $width wide, text x$scale', (tester) async {
        await _pump(
          tester,
          width: width,
          textScale: scale,
          text: 'A long comment that does not fit on the one line of the field',
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('can be given a focus from outside', (tester) async {
      final (_, focus) = await _pump(tester);
      focus.requestFocus();
      await tester.pump();
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue,
      );
    });
  });
}
