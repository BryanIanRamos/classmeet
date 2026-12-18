import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/study/presentation/screens/write_reviewer_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

Future<void> _type(WidgetTester tester, Key key, String text) async {
  final field = find.descendant(
    of: find.byKey(key),
    matching: find.byType(EditableText),
  );
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump();
}

/// Renders the reviewer editor (D-41, no frame) into
/// `design/renders/write-reviewer/`.
void main() {
  final overrides = [fakeConfigProvider.overrideWithValue(FakeConfig.instant)];

  testWidgets('write-reviewer/01_new', (tester) async {
    await renderScreen(
      tester,
      'write-reviewer/01_new',
      const WriteReviewerScreen(),
      overrides: overrides,
    );
  });

  testWidgets('write-reviewer/02_filled', (tester) async {
    await renderScreen(
      tester,
      'write-reviewer/02_filled',
      const WriteReviewerScreen(),
      overrides: overrides,
      fullPage: true,
      prepare: (tester) async {
        await _type(tester, WriteReviewerScreen.titleKey, 'Computer Basics');
        await _type(tester, WriteReviewerScreen.headingKeyOf(0), 'Input');
        await _type(
          tester,
          WriteReviewerScreen.notesKeyOf(0),
          'Keyboards and mice send data into the computer.\n\n'
          'Scanners and microphones are input devices too.',
        );
        await tester.tap(find.byKey(WriteReviewerScreen.addSectionKey));
        await tester.pump();
        await _type(tester, WriteReviewerScreen.headingKeyOf(1), 'Output');
        await _type(
          tester,
          WriteReviewerScreen.notesKeyOf(1),
          'Monitors and printers show the result.',
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
      },
    );
  });
}
