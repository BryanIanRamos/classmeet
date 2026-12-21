import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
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
import 'package:classmeet/features/study/presentation/widgets/reviewer_section_actions_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';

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
    testWidgets('the copy, the first class, one section, Save waiting', (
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
      expect(_save(tester).onPressed, isNull);
      expect(_headings(tester), ['']);
    });

    testWidgets('a title and notes save it; the reader opens it', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.writeReviewer);
      await _enter(tester, WriteReviewerScreen.titleKey, 'Computer Basics');
      expect(_save(tester).onPressed, isNull);
      await _enter(tester, WriteReviewerScreen.headingKeyOf(0), 'Input');
      expect(_save(tester).onPressed, isNull, reason: 'a heading is no notes');
      await _fill(tester);
      expect(_save(tester).onPressed, isNotNull);
      expect(find.text(WriteReviewerScreen.unfinishedNote), findsNothing);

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
      expect(_save(tester).onPressed, isNull);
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
      expect(_save(tester).onPressed, isNull);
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
}
