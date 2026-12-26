import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/display/app_code_block.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/inputs/app_dropdown.dart';
import 'package:classmeet/data/models/material.dart';
import 'package:classmeet/data/models/reviewer_draft.dart';
import 'package:classmeet/data/models/styled_text.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/material_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/study/application/reviewer_editor_controller.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:classmeet/features/study/presentation/screens/write_reviewer_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/add_reviewer_save_to.dart';
import 'package:classmeet/features/study/presentation/widgets/note_format_bar.dart';
import 'package:classmeet/features/study/presentation/widgets/reader_read_view.dart';
import 'package:classmeet/features/study/presentation/widgets/reviewer_code_field.dart';
import 'package:classmeet/features/study/presentation/widgets/reviewer_photo.dart';
import 'package:classmeet/features/study/presentation/widgets/reviewer_section_actions_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';
import 'add_reviewer_test_helpers.dart' show StubPicker;

/// Saving always fails; nothing else is used by a new reviewer's editor.
class _SaveFails implements MaterialRepository {
  @override
  Future<StudyMaterial> saveWrittenReviewer(
    ReviewerDraft draft, {
    String? materialId,
  }) async => throw const RepositoryException('offline');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Finder _in(Key key) =>
    find.descendant(of: find.byKey(key), matching: find.byType(TextField));

Future<void> _enter(WidgetTester tester, Key key, String text) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.enterText(_in(key), text);
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.last);
  await tester.tap(finder.last);
  await tester.pumpAndSettle();
}

AppButton _save(WidgetTester tester, [String label = 'Save reviewer']) => tester
    .widget(find.byWidgetPredicate((w) => w is AppButton && w.label == label));

String _text(WidgetTester tester, Key key) =>
    tester.widget<TextField>(_in(key)).controller!.text;

/// The headings as the fields hold them, top to bottom.
List<String> _headings(WidgetTester tester) => [
  for (
    var i = 0;
    find.byKey(WriteReviewerScreen.headingKeyOf(i)).evaluate().isNotEmpty;
    i++
  )
    _text(tester, WriteReviewerScreen.headingKeyOf(i)),
];

Future<void> _more(WidgetTester tester, int number) async {
  final more = find.bySemanticsLabel(WriteReviewerScreen.moreLabelOf(number));
  await tester.ensureVisible(more);
  await tester.tap(more);
  await tester.pumpAndSettle();
}

/// A title and two sections.
Future<void> _fill(WidgetTester tester) async {
  await _enter(tester, WriteReviewerScreen.titleKey, 'Computer Basics');
  await _enter(tester, WriteReviewerScreen.headingKeyOf(0), 'Input');
  await _enter(
    tester,
    WriteReviewerScreen.notesKeyOf(0),
    'Keyboards and mice send data in.\n\nScanners do too.',
  );
  await _tap(tester, find.byKey(WriteReviewerScreen.addSectionKey));
  await _enter(tester, WriteReviewerScreen.headingKeyOf(1), 'Output');
  await _enter(
    tester,
    WriteReviewerScreen.notesKeyOf(1),
    'Monitors show the result.',
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('ReviewerEditorState', () {
    test('saving needs a complete draft and no save running', () {
      const draft = ReviewerDraft(
        title: 'T',
        classId: 'ite13',
        sections: [
          ReviewerSectionDraft(notes: [StyledText('x')]),
        ],
      );
      const state = ReviewerEditorState(draft: draft);
      expect(state.canSave, isTrue);
      expect(state.copyWith(saving: true).canSave, isFalse);
      expect(const ReviewerEditorState().canSave, isFalse);
      expect(
        ReviewerEditorState(
          draft: draft.copyWith(
            sections: List.filled(
              ReviewerDraft.maxSections,
              const ReviewerSectionDraft(),
            ),
          ),
        ).canAddSection,
        isFalse,
      );
    });
  });

  group('new reviewer', () {
    testWidgets('the copy, the first class, one section, Save ready', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.writeReviewer);
      expect(find.byType(WriteReviewerScreen), findsOneWidget);
      for (final text in [
        'Write a reviewer',
        'WRITE YOUR OWN',
        'New reviewer',
        WriteReviewerScreen.body,
        'Reviewer title',
        'Save to',
        'Introduction to Computing',
        'Section 1',
        'Heading',
        'Notes',
        WriteReviewerScreen.notesHint,
        'Add section',
        WriteReviewerScreen.unfinishedNote,
        'Save reviewer',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(
        (card.tone, card.icon),
        (AppStatusTone.sage, AppIcons.notebookPen),
      );
      expect(
        _save(tester).onPressed,
        isNotNull,
        reason: 'it says what is missing',
      );
      expect(find.text(WriteReviewerScreen.titleMissing), findsNothing);
      expect(_headings(tester), ['']);
    });

    testWidgets('a title and notes save it; the reader opens it', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.writeReviewer);
      await _enter(tester, WriteReviewerScreen.titleKey, 'Computer Basics');
      await _enter(tester, WriteReviewerScreen.headingKeyOf(0), 'Input');
      await _tap(tester, find.text('Save reviewer'));
      expect(location(tester), Routes.writeReviewer);
      expect(
        find.text(WriteReviewerScreen.notesMissing),
        findsOneWidget,
        reason: 'a heading is no notes',
      );
      await _fill(tester);
      expect(find.text(WriteReviewerScreen.unfinishedNote), findsNothing);
      expect(find.text(WriteReviewerScreen.notesMissing), findsNothing);

      await _tap(tester, find.text('Save reviewer'));
      expect(location(tester), Routes.reader('written-1'));
      expect(find.byType(ReaderScreen), findsOneWidget);
      expect(find.text('Computer Basics'), findsWidgets);
      expect(find.textContaining('Input'), findsWidgets);
      expect(
        find.textContaining('Keyboards and mice send data in.'),
        findsWidgets,
      );
      expect(find.byKey(ReaderScreen.editKey), findsOneWidget);

      // Back from the reader goes to where the editor was opened.
      await tester.tap(find.byIcon(AppIcons.chevronLeft).first);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    testWidgets('it joins Your reviewers', (tester) async {
      await pumpHome(tester, location: Routes.writeReviewer);
      await _fill(tester);
      await _tap(tester, find.text('Save reviewer'));
      router(tester).go(Routes.studyTool('reviewer'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Computer Basics'), findsWidgets);
    });

    testWidgets('more moves a section, and removes it', (tester) async {
      await pumpHome(tester, location: Routes.writeReviewer);
      await _fill(tester);
      expect(_headings(tester), ['Input', 'Output']);

      await _more(tester, 1);
      expect(find.byType(ReviewerSectionActionsSheet), findsOneWidget);
      expect(find.text('Move up'), findsNothing, reason: 'the first');
      await _tap(tester, find.text('Move down'));
      expect(_headings(tester), ['Output', 'Input']);
      expect(
        _text(tester, WriteReviewerScreen.notesKeyOf(0)),
        'Monitors show the result.',
        reason: 'the notes move with their heading',
      );

      await _more(tester, 2);
      expect(find.text('Move down'), findsNothing, reason: 'the last');
      await _tap(tester, find.text('Remove section'));
      expect(_headings(tester), ['Output']);

      await _more(tester, 1);
      await _tap(tester, find.text('Remove section'));
      expect(_headings(tester), [''], reason: 'one empty section stays');
    });

    testWidgets('Save with fields missing marks them and goes to the first; '
        'filling clears them', (tester) async {
      await pumpHome(
        tester,
        size: const Size(360, 640),
        location: Routes.writeReviewer,
      );
      bool focused(Key key) =>
          tester.widget<TextField>(_in(key)).focusNode!.hasFocus;

      await _tap(tester, find.text('Save reviewer'));
      expect(location(tester), Routes.writeReviewer);
      expect(find.text(WriteReviewerScreen.titleMissing), findsOneWidget);
      expect(find.text(WriteReviewerScreen.notesMissing), findsOneWidget);
      expect(
        find.text(AddReviewerSaveTo.missingText),
        findsNothing,
        reason: 'the first class is picked',
      );
      expect(focused(WriteReviewerScreen.titleKey), isTrue);
      final note = tester.widget<Text>(
        find.text(WriteReviewerScreen.unfinishedNote),
      );
      expect(note.style!.color, AppColors.ember700);

      await _enter(tester, WriteReviewerScreen.titleKey, 'Computer Basics');
      expect(find.text(WriteReviewerScreen.titleMissing), findsNothing);
      await _tap(tester, find.text('Save reviewer'));
      expect(location(tester), Routes.writeReviewer);
      expect(focused(WriteReviewerScreen.notesKeyOf(0)), isTrue);
      expect(
        tester.getRect(find.text(WriteReviewerScreen.notesMissing)).bottom,
        lessThan(640),
        reason: 'scrolled into view',
      );

      await _enter(tester, WriteReviewerScreen.notesKeyOf(0), 'Notes.');
      expect(find.text(WriteReviewerScreen.notesMissing), findsNothing);
      await _tap(tester, find.text('Save reviewer'));
      expect(location(tester), Routes.reader('written-1'));
    });

    testWidgets('a failed save says so; an edit clears it', (tester) async {
      await pumpHome(
        tester,
        location: Routes.writeReviewer,
        overrides: [materialRepositoryProvider.overrideWithValue(_SaveFails())],
      );
      await _fill(tester);
      await _tap(tester, find.text('Save reviewer'));
      expect(location(tester), Routes.writeReviewer);
      expect(find.byType(AppAlert), findsOneWidget);
      expect(find.text(WriteReviewerScreen.saveFailedTitle), findsOneWidget);
      expect(_save(tester).onPressed, isNotNull);
      await _enter(tester, WriteReviewerScreen.titleKey, 'Computer Basics 2');
      expect(find.byType(AppAlert), findsNothing);
    });

    testWidgets('with no class it says to join one first', (tester) async {
      await pumpHome(
        tester,
        config: emptyConfig,
        location: Routes.writeReviewer,
      );
      expect(find.text(AddReviewerSaveTo.emptyTitle), findsOneWidget);
      await _enter(tester, WriteReviewerScreen.titleKey, 'T');
      await _enter(tester, WriteReviewerScreen.notesKeyOf(0), 'Notes');
      AppAlert join() => tester.widget<AppAlert>(
        find.ancestor(
          of: find.text(AddReviewerSaveTo.emptyTitle),
          matching: find.byType(AppAlert),
        ),
      );
      expect(join().tone, AppAlertTone.info);
      await _tap(tester, find.text('Save reviewer'));
      expect(location(tester), Routes.writeReviewer);
      expect(join().tone, AppAlertTone.error);
    });

    testWidgets('a failed load retries', (tester) async {
      await pumpHome(
        tester,
        config: errorConfig,
        location: Routes.writeReviewer,
      );
      expect(find.byType(ErrorState), findsOneWidget);
    });
  });

  group('edit (the reader)', () {
    testWidgets('Edit loads it; Save changes returns to the reader, '
        'updated', (tester) async {
      await pumpHome(tester, location: Routes.writeReviewer);
      await _fill(tester);
      await _tap(tester, find.text('Save reviewer'));

      await _tap(tester, find.byKey(ReaderScreen.editKey));
      expect(location(tester), Routes.editReviewer('written-1'));
      expect(find.text('Edit reviewer'), findsWidgets);
      expect(find.text('Save changes'), findsOneWidget);
      expect(_text(tester, WriteReviewerScreen.titleKey), 'Computer Basics');
      expect(_headings(tester), ['Input', 'Output']);
      expect(
        _text(tester, WriteReviewerScreen.notesKeyOf(0)),
        'Keyboards and mice send data in.\n\nScanners do too.',
      );

      await _enter(
        tester,
        WriteReviewerScreen.notesKeyOf(1),
        'Printers put it on paper.',
      );
      await _tap(tester, find.text('Save changes'));
      expect(location(tester), Routes.reader('written-1'));
      expect(find.textContaining('Printers put it on paper.'), findsWidgets);
      expect(find.textContaining('Monitors show the result.'), findsNothing);
    });

    testWidgets('a reviewer not written by the student has no Edit', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.reader('week-1'));
      expect(find.byType(ReaderScreen), findsOneWidget);
      expect(find.byKey(ReaderScreen.editKey), findsNothing);
    });

    testWidgets('editing one by link fails to load', (tester) async {
      await pumpHome(tester, location: Routes.editReviewer('week-1'));
      expect(find.byType(ErrorState), findsOneWidget);
    });
  });

  group('styles and photos (D-42)', () {
    TextEditingController notesOf(WidgetTester tester, [int block = 0]) =>
        tester
            .widget<TextField>(_in(WriteReviewerScreen.notesKeyOf(0, block)))
            .controller!;

    ReviewerSectionDraft firstSection(WidgetTester tester) =>
        ProviderScope.containerOf(
              tester.element(find.byType(WriteReviewerScreen)),
            )
            .read(reviewerEditorControllerProvider(null))
            .requireValue
            .draft
            .sections
            .first;

    Future<void> addPhoto(WidgetTester tester) async {
      await _tap(tester, find.byKey(WriteReviewerScreen.addPhotoKeyOf(0)));
      expect(find.text('Take photo'), findsOneWidget);
      await _tap(tester, find.text('Choose from gallery'));
    }

    testWidgets('the bar shows while notes are written; bold reaches the '
        'reader', (tester) async {
      await pumpHome(tester, location: Routes.writeReviewer);
      expect(find.byKey(NoteFormatBar.barKey), findsNothing);
      await _enter(tester, WriteReviewerScreen.titleKey, 'Computer Basics');
      expect(find.byKey(NoteFormatBar.barKey), findsNothing, reason: 'title');
      await _enter(
        tester,
        WriteReviewerScreen.notesKeyOf(0),
        'Keyboards send data in.',
      );
      expect(find.byKey(NoteFormatBar.barKey), findsOneWidget);
      notesOf(tester).selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 9,
      );
      await tester.pump();
      await tester.tap(find.byKey(NoteFormatBar.boldKey));
      await tester.pump();
      final run = firstSection(tester).notes.first.runs.single;
      expect((run.start, run.end, run.marks.bold), (0, 9, true));

      await _tap(tester, find.text('Save reviewer'));
      expect(find.byType(ReaderScreen), findsOneWidget);
      TextSpan? keyboards;
      for (final text in tester.widgetList<RichText>(find.byType(RichText))) {
        text.text.visitChildren((span) {
          if (span is TextSpan && span.text == 'Keyboards') keyboards = span;
          return true;
        });
      }
      expect(keyboards?.style?.fontWeight, FontWeight.w700);
    });

    testWidgets('Add photo cuts the notes at the cursor; x joins them', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.writeReviewer);
      await _enter(tester, WriteReviewerScreen.notesKeyOf(0), 'One.\n\nTwo.');
      notesOf(tester).selection = const TextSelection.collapsed(offset: 5);
      await tester.pump();
      await addPhoto(tester);
      expect(find.byKey(WriteReviewerScreen.photoKeyOf(0, 0)), findsOneWidget);
      expect(
        find.bySemanticsLabel(WriteReviewerScreen.photoLabelOf(1, 1)),
        findsOneWidget,
      );
      expect(notesOf(tester).text, 'One.');
      expect(notesOf(tester, 1).text, 'Two.');
      final section = firstSection(tester);
      expect(
        section.photos.single.path,
        'assets/images/onboarding/splash_board.webp',
      );

      // A second one, without a cursor in the section, goes after the notes.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      await addPhoto(tester);
      expect(find.byKey(WriteReviewerScreen.photoKeyOf(0, 1)), findsOneWidget);
      expect(firstSection(tester).photos, hasLength(2));
      expect(notesOf(tester, 2).text, isEmpty);

      await _tap(
        tester,
        find.byKey(WriteReviewerScreen.removePhotoKeyOf(0, 0)),
      );
      expect(find.byKey(WriteReviewerScreen.photoKeyOf(0, 1)), findsNothing);
      expect(notesOf(tester).text, 'One.\n\nTwo.');
      expect(firstSection(tester).photos, hasLength(1));
    });

    testWidgets('the reader shows the photo where it was put; Edit keeps '
        'it', (tester) async {
      await pumpHome(tester, location: Routes.writeReviewer);
      await _enter(tester, WriteReviewerScreen.titleKey, 'Computer Basics');
      await _enter(tester, WriteReviewerScreen.notesKeyOf(0), 'One.\n\nTwo.');
      notesOf(tester).selection = const TextSelection.collapsed(offset: 5);
      await tester.pump();
      await addPhoto(tester);
      await _tap(tester, find.text('Save reviewer'));

      expect(find.byType(ReaderScreen), findsOneWidget);
      final photo = find.byKey(ReaderReadView.photoKeyOf('written-1-s1', 0));
      expect(photo, findsOneWidget);
      expect(
        find.bySemanticsLabel(ReaderReadView.photoLabelOf(1, '1')),
        findsOneWidget,
      );
      final top = tester.getRect(photo);
      expect(tester.getRect(find.text('One.')).bottom, lessThan(top.top));
      expect(tester.getRect(find.text('Two.')).top, greaterThan(top.bottom));

      await _tap(tester, find.byKey(ReaderScreen.editKey));
      expect(find.byKey(WriteReviewerScreen.photoKeyOf(0, 0)), findsOneWidget);
      expect(notesOf(tester).text, 'One.');
      expect(notesOf(tester, 1).text, 'Two.');
    });

    testWidgets('lists from the bar reach the reader with a hanging '
        'indent', (tester) async {
      await pumpHome(tester, location: Routes.writeReviewer);
      await _enter(tester, WriteReviewerScreen.titleKey, 'Computer Basics');
      await _enter(
        tester,
        WriteReviewerScreen.notesKeyOf(0),
        'Keyboard\nMouse\n\nFetch\nDecode',
      );
      notesOf(tester).selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 14,
      );
      await tester.pump();
      await tester.tap(find.byKey(NoteFormatBar.bulletsKey));
      await tester.pump();
      final notes = notesOf(tester);
      notes.selection = TextSelection.collapsed(offset: notes.text.length);
      await tester.pump();
      await tester.tap(find.byKey(NoteFormatBar.numbersKey));
      await tester.pump();
      expect(notesOf(tester).text, '• Keyboard\n• Mouse\n\nFetch\n1. Decode');
      notesOf(tester).selection = const TextSelection(
        baseOffset: 21,
        extentOffset: 34,
      );
      await tester.pump();
      await tester.tap(find.byKey(NoteFormatBar.numbersKey));
      await tester.pump();
      expect(
        notesOf(tester).text,
        '• Keyboard\n• Mouse\n\n1. Fetch\n2. Decode',
      );

      await _tap(tester, find.text('Save reviewer'));
      expect(find.byType(ReaderScreen), findsOneWidget);
      expect(find.text('•'), findsNWidgets(2));
      expect(find.text('2.'), findsOneWidget);
      final marker = tester.getRect(find.text('•').first);
      final keyboard = tester.getRect(find.text('Keyboard'));
      expect(
        keyboard.left - marker.left,
        moreOrLessEquals(ReaderReadView.listMarkerWidth),
      );
      expect(find.text('Decode'), findsOneWidget);
    });

    testWidgets('a photo opens full screen; x closes it', (tester) async {
      await pumpHome(tester, location: Routes.writeReviewer);
      await addPhoto(tester);
      await _tap(tester, find.byType(ReviewerPhotoImage));
      expect(find.byType(ReviewerPhotoViewer), findsOneWidget);
      await tester.tap(find.byTooltip(ReviewerPhotoViewer.closeLabel));
      await tester.pumpAndSettle();
      expect(find.byType(ReviewerPhotoViewer), findsNothing);
      expect(find.byType(WriteReviewerScreen), findsOneWidget);
    });

    testWidgets('a photo that cannot be picked shows a notice', (tester) async {
      final picker = StubPicker()..failWith = Exception('no access');
      await pumpHome(
        tester,
        location: Routes.writeReviewer,
        overrides: [notePickerProvider.overrideWithValue(picker)],
      );
      await addPhoto(tester);
      expect(picker.opened, ['gallery']);
      expect(find.text(WriteReviewerScreen.photoFailedTitle), findsOneWidget);
      expect(find.byType(ReviewerPhotoImage), findsNothing);
    });

    testWidgets('fits 360 with a photo and the bar', (tester) async {
      await pumpHome(
        tester,
        size: const Size(360, 640),
        location: Routes.writeReviewer,
      );
      await addPhoto(tester);
      await _enter(tester, WriteReviewerScreen.notesKeyOf(0, 1), 'After.');
      await tester.tap(find.byKey(NoteFormatBar.colourKey));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  group('sizes', () {
    for (final size in const [Size(360, 640), Size(320, 568)]) {
      testWidgets('fits ${size.width.round()} wide, large text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpHome(tester, size: size, location: Routes.writeReviewer);
        expect(tester.takeException(), isNull, reason: 'empty');
        await _fill(tester);
        await _enter(
          tester,
          WriteReviewerScreen.notesKeyOf(0),
          List.filled(
            12,
            'A long line of notes about input devices.',
          ).join('\n'),
        );
        expect(tester.takeException(), isNull, reason: 'filled');
        await _more(tester, 1);
        expect(tester.takeException(), isNull, reason: 'sheet');
      });
    }

    testWidgets('Save rides above the keyboard', (tester) async {
      await pumpHome(
        tester,
        size: const Size(360, 640),
        location: Routes.writeReviewer,
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.text('Save reviewer')).bottom,
        lessThanOrEqualTo(640 - 300),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('code blocks (D-50)', () {
    TextEditingController notesOf(WidgetTester tester, [int block = 0]) =>
        tester
            .widget<TextField>(_in(WriteReviewerScreen.notesKeyOf(0, block)))
            .controller!;

    ReviewerSectionDraft firstSection(WidgetTester tester) =>
        ProviderScope.containerOf(
              tester.element(find.byType(WriteReviewerScreen)),
            )
            .read(reviewerEditorControllerProvider(null))
            .requireValue
            .draft
            .sections
            .first;

    Finder codeField(int insert) => find.descendant(
      of: find.byKey(WriteReviewerScreen.codeKeyOf(0, insert)),
      matching: find.byType(TextField),
    );

    Future<void> pickLanguage(WidgetTester tester, String label) async {
      await _tap(
        tester,
        find.descendant(
          of: find.byKey(WriteReviewerScreen.codeLanguageKeyOf(0, 0)),
          matching: find.byKey(AppDropdown.boxKey),
        ),
      );
      await _tap(tester, find.text(label));
    }

    testWidgets('Add code cuts the notes at the cursor and puts the cursor '
        'in the code; the reader shows it there; Edit keeps it', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.writeReviewer);
      await _enter(tester, WriteReviewerScreen.titleKey, 'Loops');
      await _enter(tester, WriteReviewerScreen.notesKeyOf(0), 'One.\n\nTwo.');
      notesOf(tester).selection = const TextSelection.collapsed(offset: 5);
      await tester.pump();
      await _tap(tester, find.byKey(WriteReviewerScreen.addCodeKeyOf(0)));

      expect(find.byKey(WriteReviewerScreen.codeKeyOf(0, 0)), findsOneWidget);
      expect(notesOf(tester).text, 'One.');
      expect(notesOf(tester, 1).text, 'Two.');
      final field = tester.widget<TextField>(codeField(0));
      expect(field.focusNode!.hasFocus, isTrue, reason: 'cursor in the code');
      expect(field.autocorrect, isFalse);
      expect(field.enableSuggestions, isFalse);

      await tester.enterText(codeField(0), 'for i in range(3):\n    print(i)');
      await tester.pump();
      await pickLanguage(tester, 'Python');
      final code = firstSection(tester).codes.single;
      expect(code.code, 'for i in range(3):\n    print(i)');
      expect(code.language, 'python');

      await _tap(tester, find.text('Save reviewer'));
      expect(find.byType(ReaderScreen), findsOneWidget);
      final block = find.byKey(ReaderReadView.codeKeyOf('written-1-s1', 0));
      expect(block, findsOneWidget);
      expect(
        find.descendant(of: block, matching: find.text('Python')),
        findsOneWidget,
      );
      final rect = tester.getRect(block);
      expect(tester.getRect(find.text('One.')).bottom, lessThan(rect.top));
      expect(tester.getRect(find.text('Two.')).top, greaterThan(rect.bottom));

      await _tap(tester, find.byKey(ReaderScreen.editKey));
      expect(
        tester.widget<TextField>(codeField(0)).controller!.text,
        'for i in range(3):\n    print(i)',
      );
      expect(
        find.descendant(
          of: find.byKey(WriteReviewerScreen.codeLanguageKeyOf(0, 0)),
          matching: find.text('Python'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('x takes the code out and joins the notes', (tester) async {
      await pumpHome(tester, location: Routes.writeReviewer);
      await _enter(tester, WriteReviewerScreen.notesKeyOf(0), 'One.\n\nTwo.');
      notesOf(tester).selection = const TextSelection.collapsed(offset: 5);
      await tester.pump();
      await _tap(tester, find.byKey(WriteReviewerScreen.addCodeKeyOf(0)));
      await _tap(tester, find.byKey(WriteReviewerScreen.removeCodeKeyOf(0, 0)));
      expect(find.byType(ReviewerCodeField), findsNothing);
      expect(notesOf(tester).text, 'One.\n\nTwo.');
      expect(firstSection(tester).inserts, isEmpty);
    });

    testWidgets('an empty code block is left out of the reader', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.writeReviewer);
      await _enter(tester, WriteReviewerScreen.titleKey, 'Loops');
      await _enter(tester, WriteReviewerScreen.notesKeyOf(0), 'One.');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      await _tap(tester, find.byKey(WriteReviewerScreen.addCodeKeyOf(0)));
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      await _tap(tester, find.text('Save reviewer'));
      expect(find.byType(ReaderScreen), findsOneWidget);
      expect(find.byType(AppCodeBlock), findsNothing);
    });

    testWidgets('fits a 360 phone with a code block', (tester) async {
      await pumpHome(
        tester,
        location: Routes.writeReviewer,
        size: const Size(360, 640),
      );
      await _tap(tester, find.byKey(WriteReviewerScreen.addCodeKeyOf(0)));
      expect(find.byType(ReviewerCodeField), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
