import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/widgets/display/app_code_block.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/coming_soon_screen.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/layout/app_sheet.dart';
import 'package:classmeet/core/widgets/navigation/app_tabs.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/classroom_samples.dart';
import 'package:classmeet/data/models/reader.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:classmeet/features/study/application/reader_controller.dart';
import 'package:classmeet/features/study/presentation/screens/reader_summary_screen.dart';
import 'package:classmeet/features/study/presentation/screens/worked_example_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/reader_listen_view.dart';
import 'package:classmeet/features/study/presentation/widgets/reader_paragraph.dart';
import 'package:classmeet/features/study/presentation/widgets/reader_read_view.dart';
import 'package:classmeet/features/study/presentation/widgets/reader_selection_toolbar.dart';
import 'package:classmeet/features/study/presentation/widgets/reader_visual_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';
import 'reader_test_helpers.dart';

const _highlighted = 'A computer follows the input–process–output cycle.';
const _firstSentence =
    'A computer is an electronic device that accepts data as input, '
    'processes that data using instructions, and produces useful output.';

/// A reader whose highlights cannot be saved.
TestReaderRepository _failingHighlights() => TestReaderRepository(
  onAddHighlight: (_, _) async =>
      throw const RepositoryException('save failed'),
);

/// A reader that records the highlights it saves, answering after [delay].
({TestReaderRepository repo, List<Highlight> saved}) _slowHighlights(
  Duration delay,
) {
  final saved = <Highlight>[];
  final repo = TestReaderRepository(
    onAddHighlight: (highlight, base) async {
      await Future<void>.delayed(delay);
      saved.add(highlight);
      return base.addHighlight(highlight);
    },
  );
  return (repo: repo, saved: saved);
}

Future<void> _open(
  WidgetTester tester, {
  String materialId = 'week-1',
  String? tab,
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  Override? reader,
}) {
  return pumpHome(
    tester,
    config: config,
    size: size,
    location: Routes.reader(materialId, tab: tab),
    overrides: [?reader],
  );
}

Finder _band(String text) => find.ancestor(
  of: find.textContaining(text, findRichText: true),
  matching: find.byWidgetPredicate(
    (w) =>
        w is DecoratedBox &&
        w.decoration is BoxDecoration &&
        (w.decoration as BoxDecoration).color == AppColors.plume50,
  ),
);

Future<void> _tapSentence(WidgetTester tester, String sentence) async {
  await tester.tapOnText(find.textRange.ofSubstring(sentence));
  await tester.pumpAndSettle();
}

void main() {
  group('reader (87)', () {
    testWidgets('shows the material, its class, progress and sections', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Week 1: Computer Basics'), findsOneWidget);
      expect(find.text('Computer Basics'), findsOneWidget);
      expect(find.text('ITE13 · Introduction to Computing'), findsOneWidget);
      expect(find.text('40% read'), findsOneWidget);
      for (final mode in ['Read', 'Visual', 'Listen', 'Summary']) {
        expect(find.text(mode), findsOneWidget);
      }
      expect(find.text('Section 1 of 2'), findsOneWidget);
      expect(find.text('1.1 What is a computer?'), findsOneWidget);
      expect(find.text('1.2 Parts of a computer'), findsOneWidget);
      expect(find.byType(ReaderSelectionToolbar), findsNothing);
    });

    testWidgets("a class's shared reviewer opens (CF2, CF3)", (tester) async {
      await _open(tester, materialId: ite13ReviewerId);
      expect(find.text('Reviewer: 1NF to 3NF'), findsWidgets);
      expect(find.text('ITE13 · Introduction to Computing'), findsOneWidget);
      expect(find.textContaining('First normal form'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the saved highlight is a Plume-50 band', (tester) async {
      await _open(tester);
      expect(_band(_highlighted), findsOneWidget);
      expect(_band('A computer is an electronic device'), findsNothing);
    });

    testWidgets('tapping a sentence picks it; tapping it again lets go', (
      tester,
    ) async {
      await _open(tester);
      await _tapSentence(tester, 'produces useful output.');
      expect(find.byType(ReaderSelectionToolbar), findsOneWidget);
      for (final action in ExplainAction.values) {
        expect(find.text(action.label), findsOneWidget);
      }
      expect(_band(_firstSentence), findsOneWidget);

      await _tapSentence(tester, 'produces useful output.');
      expect(find.byType(ReaderSelectionToolbar), findsNothing);
    });

    testWidgets('tapping off the text lets the pick go', (tester) async {
      await _open(tester);
      await _tapSentence(tester, 'produces useful output.');
      await tester.tap(find.text('Section 1 of 2'));
      await tester.pumpAndSettle();
      // The line above the text is outside the scroll area: the pick stays.
      expect(find.byType(ReaderSelectionToolbar), findsOneWidget);
      await tester.tapAt(
        tester.getBottomRight(find.byType(SingleChildScrollView).last) -
            const Offset(4, 40),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ReaderSelectionToolbar), findsNothing);
    });

    testWidgets('Highlight saves the sentence and draws it as a band', (
      tester,
    ) async {
      final (:repo, :saved) = _slowHighlights(Duration.zero);
      await _open(
        tester,
        reader: readerRepositoryProvider.overrideWithValue(repo),
      );
      await _tapSentence(tester, 'produces useful output.');
      await tester.tap(find.byKey(const ValueKey('reader-toolbar-highlight')));
      await tester.pumpAndSettle();
      expect(saved, hasLength(1));
      expect(saved.single.text, _firstSentence);
      expect(saved.single.sectionId, 'week-1-1-1');
      expect(saved.single.start, 0);
      expect(saved.single.end, _firstSentence.length);
      expect(find.byType(ReaderSelectionToolbar), findsNothing);
      expect(_band(_firstSentence), findsOneWidget);
    });

    testWidgets('highlighting a highlighted sentence saves nothing', (
      tester,
    ) async {
      final (:repo, :saved) = _slowHighlights(Duration.zero);
      await _open(
        tester,
        reader: readerRepositoryProvider.overrideWithValue(repo),
      );
      await _tapSentence(tester, 'input–process–output cycle.');
      await tester.tap(find.byKey(const ValueKey('reader-toolbar-highlight')));
      await tester.pumpAndSettle();
      expect(saved, isEmpty);
    });

    testWidgets('a highlight that fails to save shows a notice', (
      tester,
    ) async {
      await _open(
        tester,
        reader: readerRepositoryProvider.overrideWithValue(
          _failingHighlights(),
        ),
      );
      await _tapSentence(tester, 'produces useful output.');
      await tester.tap(find.byKey(const ValueKey('reader-toolbar-highlight')));
      await tester.pumpAndSettle();
      expect(find.text('Could not save the highlight'), findsOneWidget);
      expect(_band(_firstSentence), findsNothing);

      expect(find.byType(AppAlert), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Dismiss'));
      await tester.pumpAndSettle();
      expect(find.text('Could not save the highlight'), findsNothing);
    });

    testWidgets('leaving while a highlight is saved does not throw', (
      tester,
    ) async {
      final (:repo, saved: _) = _slowHighlights(
        const Duration(milliseconds: 300),
      );
      await _open(
        tester,
        reader: readerRepositoryProvider.overrideWithValue(repo),
      );
      await _tapSentence(tester, 'produces useful output.');
      await tester.tap(find.byKey(const ValueKey('reader-toolbar-highlight')));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(location(tester), Routes.home);
    });

    testWidgets('Explain opens the explain sheet', (tester) async {
      await _open(tester);
      await _tapSentence(tester, 'produces useful output.');
      await tester.tap(find.byKey(const ValueKey('reader-toolbar-explain')));
      await tester.pumpAndSettle();
      expect(find.byType(AppSheet), findsOneWidget);
      await tester.tapAt(const Offset(200, 100));
      await tester.pumpAndSettle();
      expect(find.byType(AppSheet), findsNothing);
    });

    testWidgets('Example opens the worked example (CS11), then back', (
      tester,
    ) async {
      await _open(tester);
      await _tapSentence(tester, 'produces useful output.');
      await tester.tap(find.byKey(const ValueKey('reader-toolbar-example')));
      await tester.pumpAndSettle();
      expect(find.byType(AppSheet), findsNothing);
      expect(find.byType(WorkedExampleScreen), findsOneWidget);
      expect(location(tester), Routes.readerExample('week-1'));
      await tester.tap(find.text(WorkedExampleScreen.backLabel));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.reader('week-1'));
      // The pick is gone: no toolbar over the reader.
      expect(find.byType(ReaderSelectionToolbar), findsNothing);
    });

    testWidgets('Quiz me plays a quick question, then back to the reader', (
      tester,
    ) async {
      await _open(tester);
      await _tapSentence(tester, 'produces useful output.');
      await tester.tap(find.byKey(const ValueKey('reader-toolbar-quizMe')));
      await tester.pumpAndSettle();
      expect(find.byType(QuestionScreen), findsOneWidget);
      expect(find.text('Quick practice'), findsOneWidget);
      expect(find.byType(ComingSoonScreen), findsNothing);

      await tester.tap(find.text('Keyboard'));
      await tester.pumpAndSettle();
      expect(find.text('Correct!'), findsOneWidget);
      await tester.ensureVisible(find.text(QuestionScreen.backToReaderLabel));
      await tester.tap(find.text(QuestionScreen.backToReaderLabel));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.reader('week-1'));
      expect(find.byType(QuestionScreen), findsNothing);
    });

    testWidgets('"Section N of M" follows the scroll', (tester) async {
      await _open(tester, size: const Size(360, 640));
      expect(find.text('Section 1 of 2'), findsOneWidget);
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();
      expect(find.text('Section 2 of 2'), findsOneWidget);
    });

    testWidgets('the mode tabs switch the view', (tester) async {
      await _open(tester);
      await tester.tap(find.text('Visual'));
      await tester.pumpAndSettle();
      expect(find.byType(ReaderVisualView), findsOneWidget);
      await tester.tap(find.text('Listen'));
      await tester.pumpAndSettle();
      expect(find.byType(ReaderListenView), findsOneWidget);
      // Summary is a page of its own (CS10); back, the tab is still Listen.
      await tester.tap(find.text('Summary'));
      await tester.pumpAndSettle();
      expect(find.byType(ReaderSummaryScreen), findsOneWidget);
      expect(location(tester), Routes.readerSummary('week-1'));
      await tester.tap(find.text(ReaderSummaryScreen.backLabel));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.reader('week-1'));
      expect(find.byType(ReaderListenView), findsOneWidget);
      await tester.tap(find.text('Read'));
      await tester.pumpAndSettle();
      expect(find.text('1.1 What is a computer?'), findsOneWidget);
    });

    testWidgets('a ?tab=summary link opens the summary over the reader', (
      tester,
    ) async {
      await pumpHome(tester);
      router(tester).go(Routes.reader('week-1', tab: 'summary'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.readerSummary('week-1'));
      expect(find.byType(ReaderSummaryScreen), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.reader('week-1'));
      expect(find.text('1.1 What is a computer?'), findsOneWidget);
    });

    testWidgets('?tab=visual opens on Visual', (tester) async {
      await _open(tester, tab: 'visual');
      expect(find.byType(ReaderVisualView), findsOneWidget);
    });

    testWidgets('empty scenario: nothing to read yet', (tester) async {
      await _open(tester, config: emptyConfig);
      expect(find.text('Nothing to read yet'), findsOneWidget);
    });

    testWidgets('error scenario: a retryable error', (tester) async {
      await _open(tester, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
    });

    testWidgets('an unknown material is an error', (tester) async {
      await _open(tester, materialId: 'nope');
      expect(find.byType(ErrorState), findsOneWidget);
    });

    testWidgets('no overflow at 360 and 428', (tester) async {
      for (final size in const [Size(360, 800), Size(428, 926)]) {
        await _open(tester, size: size);
        await _tapSentence(tester, 'produces useful output.');
        expect(tester.takeException(), isNull, reason: '$size');
      }
    });
  });

  group('ReaderParagraph.sentencesOf', () {
    test('splits after . ! ? and keeps closing quotes', () {
      const text = 'One. Two! "Three?" Four';
      final parts = [
        for (final r in ReaderParagraph.sentencesOf(text))
          text.substring(r.start, r.end),
      ];
      expect(parts, ['One.', 'Two!', '"Three?"', 'Four']);
    });

    test('a paragraph without an ending is one sentence', () {
      expect(ReaderParagraph.sentencesOf('no ending here'), hasLength(1));
    });
  });

  group('ReaderController', () {
    test('a missing class only drops the subtitle', () async {
      final container = ProviderContainer(
        overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      );
      addTearDown(container.dispose);
      final sub = container.listen(
        readerControllerProvider('week-1'),
        (_, _) {},
      );
      addTearDown(sub.close);
      final state = await container.read(
        readerControllerProvider('week-1').future,
      );
      expect(state.classLabel, 'ITE13 · Introduction to Computing');
      expect(state.readFraction, closeTo(0.4, 1e-9));
    });
  });

  // The test font is far wider than Plus Jakarta Sans; whether the pills fit
  // only holds with the real fonts. Keep this group last: loading fonts
  // changes every test after it.
  group('with the real fonts', () {
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await loadAppFonts();
    });

    testWidgets('the tabs share the width at 428 and scroll at 360', (
      tester,
    ) async {
      await _open(tester);
      expect(tester.widget<AppTabs>(find.byType(AppTabs)).scrollable, isFalse);
      await _open(tester, size: const Size(360, 800));
      expect(tester.widget<AppTabs>(find.byType(AppTabs)).scrollable, isTrue);
      expect(tester.takeException(), isNull);
    });
  });

  group('code blocks (D-50)', () {
    const reviewer = 'data-structures-reviewer';

    testWidgets('sit between the paragraphs where they belong', (tester) async {
      await _open(tester, materialId: reviewer);
      final python = find.byKey(ReaderReadView.codeKeyOf('$reviewer-1', 0));
      final js = find.byKey(ReaderReadView.codeKeyOf('$reviewer-1', 1));
      expect(python, findsOneWidget);
      expect(js, findsOneWidget);
      expect(
        find.descendant(of: python, matching: find.text('Python')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: js, matching: find.text('JavaScript')),
        findsOneWidget,
      );

      double top(Finder f) => tester.getTopLeft(f).dy;
      final stack = find.textContaining('A stack is', findRichText: true);
      final queue = find.textContaining('A queue is', findRichText: true);
      expect(top(stack), lessThan(top(python)));
      expect(top(python), lessThan(top(queue)));
      expect(top(queue), lessThan(top(js)));
      expect(tester.takeException(), isNull);
    });

    testWidgets('fit a 360 phone; long lines scroll inside the block', (
      tester,
    ) async {
      await _open(tester, materialId: reviewer, size: const Size(360, 800));
      expect(find.byType(AppCodeBlock), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Listen reads the paragraphs, not the code', (tester) async {
      await _open(tester, materialId: reviewer, tab: 'listen');
      expect(find.byType(ReaderListenView), findsOneWidget);
      expect(
        find.textContaining('A stack is', findRichText: true),
        findsWidgets,
      );
      expect(
        find.textContaining('stack.append', findRichText: true),
        findsNothing,
      );
      expect(find.byType(AppCodeBlock), findsNothing);
    });
  });
}
