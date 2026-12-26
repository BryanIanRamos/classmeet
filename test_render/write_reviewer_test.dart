import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_reader_repository.dart';
import 'package:classmeet/data/models/reviewer_draft.dart';
import 'package:classmeet/data/models/styled_text.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:classmeet/features/study/presentation/screens/write_reviewer_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/note_format_bar.dart';
import 'package:classmeet/features/study/presentation/widgets/rich_notes_controller.dart';
import 'package:flutter/material.dart';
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

RichNotesController _notes(WidgetTester tester, [int block = 0]) =>
    tester
            .widget<TextField>(
              find.descendant(
                of: find.byKey(WriteReviewerScreen.notesKeyOf(0, block)),
                matching: find.byType(TextField),
              ),
            )
            .controller!
        as RichNotesController;

/// Selects [word] in [notes] and gives it [change].
void _style(RichNotesController notes, String word, void Function() change) {
  final start = notes.text.indexOf(word);
  notes.selection = TextSelection(
    baseOffset: start,
    extentOffset: start + word.length,
  );
  change();
}

const _first = 'Keyboards and mice send data into the computer.';
const _second = 'Scanners and microphones are input devices too.';

/// Renders the reviewer editor (D-41, no frame) into
/// `design/renders/write-reviewer/`, with styles and a photo (D-42).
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

  testWidgets('write-reviewer/03_styled_photo', (tester) async {
    await renderScreen(
      tester,
      'write-reviewer/03_styled_photo',
      const WriteReviewerScreen(),
      overrides: overrides,
      prepare: (tester) async {
        await _type(tester, WriteReviewerScreen.titleKey, 'Computer Basics');
        await _type(tester, WriteReviewerScreen.headingKeyOf(0), 'Input');
        await _type(
          tester,
          WriteReviewerScreen.notesKeyOf(0),
          '$_first\n\n$_second',
        );
        final notes = _notes(tester);
        _style(notes, 'Keyboards', notes.toggleBold);
        _style(notes, 'send data', () => notes.setTint(TextTint.red));
        _style(notes, 'computer', () => notes.setSize(TextSize.large));
        notes.selection = const TextSelection.collapsed(offset: _first.length);
        await tester.pump();
        await tester.tap(find.byKey(WriteReviewerScreen.addPhotoKeyOf(0)));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose from gallery'));
        await tester.pumpAndSettle();
        // Write in the notes after the photo, with the colours open.
        await _type(tester, WriteReviewerScreen.notesKeyOf(0, 1), _second);
        final after = _notes(tester, 1);
        _style(after, 'Scanners', after.toggleItalic);
        await tester.pump();
        await tester.tap(find.byKey(NoteFormatBar.colourKey));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(WriteReviewerScreen.photoKeyOf(0, 0)),
        );
        await tester.pumpAndSettle();
      },
    );
  });

  testWidgets('write-reviewer/04_reader', (tester) async {
    const draft = ReviewerDraft(
      title: 'Computer Basics',
      classId: 'ite13',
      sections: [
        ReviewerSectionDraft(
          heading: 'Input',
          notes: [
            StyledText(_first, [
              StyleRun(
                start: 0,
                end: 9,
                marks: (
                  bold: true,
                  italic: false,
                  tint: TextTint.plain,
                  size: TextSize.normal,
                ),
              ),
              StyleRun(
                start: 19,
                end: 28,
                marks: (
                  bold: false,
                  italic: false,
                  tint: TextTint.red,
                  size: TextSize.normal,
                ),
              ),
            ]),
            StyledText(_second, [
              StyleRun(
                start: 0,
                end: 8,
                marks: (
                  bold: false,
                  italic: true,
                  tint: TextTint.blue,
                  size: TextSize.large,
                ),
              ),
            ]),
          ],
          inserts: [
            ReviewerPhoto('assets/images/onboarding/splash_board.webp'),
          ],
        ),
        ReviewerSectionDraft(
          heading: 'Lists',
          notes: [
            StyledText(
              'Input devices send data in:\n'
              '• Keyboard\n'
              '• Mouse\n'
              '• Scanner, which turns paper pages into pictures the computer '
              'can store\n\n'
              'How the CPU runs an instruction:\n'
              '1. Fetch the instruction from memory\n'
              '2. Decode what it means\n'
              '3. Execute it',
              [
                StyleRun(
                  start: 30,
                  end: 38,
                  marks: (
                    bold: true,
                    italic: false,
                    tint: TextTint.plain,
                    size: TextSize.normal,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    final reader = FakeReaderRepository(FakeConfig.instant)
      ..putSections('week-1', draft.toSections('week-1'), label: draft.title);
    await renderScreen(
      tester,
      'write-reviewer/04_reader',
      const ReaderScreen(materialId: 'week-1'),
      fullPage: true,
      overrides: [
        ...overrides,
        readerRepositoryProvider.overrideWithValue(reader),
      ],
    );
  });

  testWidgets('write-reviewer/05_missing', (tester) async {
    await renderScreen(
      tester,
      'write-reviewer/05_missing',
      const WriteReviewerScreen(),
      overrides: overrides,
      prepare: (tester) async {
        await tester.tap(find.text('Save reviewer'));
        await tester.pumpAndSettle();
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
      },
    );
  });

  // Code (D-50): a code block in the editor, cut into the notes.
  testWidgets('write-reviewer/06_code', (tester) async {
    await renderScreen(
      tester,
      'write-reviewer/06_code',
      const WriteReviewerScreen(),
      overrides: overrides,
      fullPage: true,
      prepare: (tester) async {
        await _type(tester, WriteReviewerScreen.titleKey, 'Loops');
        await _type(
          tester,
          WriteReviewerScreen.notesKeyOf(0),
          'A for loop repeats its body once per item.\n\n'
          'range(3) gives 0, 1 and 2.',
        );
        _notes(tester).selection = const TextSelection.collapsed(offset: 43);
        await tester.pump();
        await tester.tap(find.byKey(WriteReviewerScreen.addCodeKeyOf(0)));
        await tester.pumpAndSettle();
        await _type(
          tester,
          WriteReviewerScreen.codeKeyOf(0, 0),
          'for i in range(3):\n    print(i)',
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
      },
    );
  });
}
