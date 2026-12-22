import 'dart:async';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/app_progress_bar.dart';
import 'package:classmeet/core/widgets/feedback/coming_soon_screen.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/data/fakes/fake_attempt_repository.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_mistake_repository.dart';
import 'package:classmeet/data/fakes/fake_quiz_repository.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/mistake.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/mistake_practice_starter.dart';
import 'package:classmeet/features/play/presentation/screens/mistake_bank_screen.dart';
import 'package:classmeet/features/play/presentation/screens/mistake_question_screen.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/leave_game_sheet.dart';
import 'package:classmeet/features/play/presentation/widgets/mistake_class_filter.dart';
import 'package:classmeet/features/play/presentation/widgets/mistake_row.dart';
import 'package:classmeet/features/play/presentation/widgets/mistake_summary_card.dart';
import 'package:classmeet/features/play/presentation/widgets/question_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart' show Ref;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart' show pumpHome;
import 'mistake_bank_test_helpers.dart';

const _practiceLabel = 'Practice due mistakes';

final _rows = find.byType(MistakeRow);
final _practice = find.widgetWithText(AppButton, _practiceLabel);
final _back = find.bySemanticsLabel('Back');

/// Where a run opens: `/play/run/<attempt id>`.
final _runPrefix = Routes.question('');

Finder _chip(String? classCode) =>
    find.byKey(MistakeClassFilter.chipKey(classCode));

/// The entries of the rows built, top to bottom.
List<MistakeEntry> _listed(WidgetTester tester) => [
  for (final row in tester.widgetList<MistakeRow>(_rows)) row.entry,
];

/// The class codes of the chips, All as null.
const _allChips = <String?>[null, ...sampleClassCodes];

/// The one chip that is chosen (null is All).
String? _chosen(WidgetTester tester) {
  final chosen = [
    for (final code in _allChips)
      if (tester.widget<AppChip>(_chip(code)).selected) code,
  ];
  expect(chosen, hasLength(1), reason: 'one chip is chosen');
  return chosen.single;
}

AppButton _practiceButton(WidgetTester tester) =>
    tester.widget<AppButton>(_practice);

/// Taps the chip of [classCode] and lets its list load.
Future<void> _choose(WidgetTester tester, String? classCode) async {
  await tester.ensureVisible(_chip(classCode));
  await tester.tap(_chip(classCode));
  await tester.pumpAndSettle();
}

/// Taps the chip of [classCode] and looks at the page while its list loads.
Future<void> _chooseWhileLoading(WidgetTester tester, String? classCode) async {
  await tester.ensureVisible(_chip(classCode));
  await tester.tap(_chip(classCode));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// Whether the text [text] on screen had to be cut at its last line.
bool _cut(WidgetTester tester, String text) => tester
    .renderObjectList<RenderParagraph>(find.text(text))
    .any((paragraph) => paragraph.didExceedMaxLines);

/// The start notice sits over the practice button, both whole and on a
/// screen of [size], with nothing overflowing.
void _expectNoticeOverButton(WidgetTester tester, Size size) {
  expect(tester.takeException(), isNull);
  final notice = tester.getRect(find.byType(AppAlert));
  final button = tester.getRect(_practice);
  expect(notice.bottom, lessThanOrEqualTo(button.top));
  expect(notice.top, greaterThanOrEqualTo(0));
  expect(button.bottom, lessThanOrEqualTo(size.height));
  expect(notice.left, button.left);
  expect(notice.right, button.right);
}

/// The app's attempt fake, on the app's quiz and mistake fakes, whose
/// practice starts are counted and can fail ([fail], on by default) or be
/// held ([hold]).
class _FlakyPractice extends FakeAttemptRepository {
  _FlakyPractice(Ref ref)
    : super(
        FakeConfig.instant,
        quizzes: ref.watch(quizRepositoryProvider) as FakeQuizRepository,
        mistakes: ref.watch(mistakeRepositoryProvider) as FakeMistakeRepository,
        wallet: ref.watch(walletRepositoryProvider),
      );

  bool fail = true;
  Completer<void>? hold;
  int starts = 0;

  @override
  Future<Attempt?> startMistakePractice({String? classCode}) async {
    starts++;
    await hold?.future;
    if (fail) throw stubFailure;
    return super.startMistakePractice(classCode: classCode);
  }
}

void main() {
  // Real type, so wraps and heights are the shipped ones.
  setUpAll(loadAppFonts);

  group('MistakeBankScreen (127): the design', () {
    testWidgets('shows the summary card as the design words it', (
      tester,
    ) async {
      await openBank(tester);
      expect(location(tester), Routes.mistakeBank);
      expect(find.text('Mistake Bank'), findsOneWidget);
      expect(find.text('38 questions'), findsOneWidget);
      expect(find.text('Waiting to be mastered'), findsOneWidget);
      expect(
        find.text(
          'Practice missed questions until you answer each one correctly '
          'twice in a row.',
        ),
        findsOneWidget,
      );
      expect(find.text('12 of 38 mastered'), findsOneWidget);
      // The bar shows the true share (the design draws five fixed segments,
      // INC-31), with a square-ended fill.
      final bar = tester.widget<AppProgressBar>(find.byType(AppProgressBar));
      expect(bar.value, closeTo(12 / 38, 1e-9));
      expect(bar.flatFill, isTrue);
      expect(bar.segments, isNull);
    });

    testWidgets('shows All and a chip per class, All chosen', (tester) async {
      await openBank(tester);
      for (final label in ['All', ...sampleClassCodes]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(tester.widgetList(find.byType(AppChip)), hasLength(4));
      expect(_chosen(tester), isNull, reason: 'All');
    });

    testWidgets('lists the design rows first, with their lines', (
      tester,
    ) async {
      await openBank(tester);
      final listed = _listed(tester);
      for (var i = 0; i < designRows.length; i++) {
        final (prompt, line) = designRows[i];
        expect(listed[i].prompt, prompt, reason: 'row $i');
        final row = _rows.at(i);
        expect(
          find.descendant(of: row, matching: find.text(prompt)),
          findsOneWidget,
          reason: prompt,
        );
        expect(
          find.descendant(of: row, matching: find.text(line)),
          findsOneWidget,
          reason: line,
        );
      }
    });

    testWidgets('has "Practice due mistakes" under the list, enabled', (
      tester,
    ) async {
      await openBank(tester);
      expect(_practice, findsOneWidget);
      expect(_practiceButton(tester).onPressed, isNotNull);
      expect(_practiceButton(tester).expand, isTrue);
      // It is the page's only AppButton: the chips and rows are not buttons.
      expect(find.byType(AppButton), findsOneWidget);
    });

    testWidgets('lists what is still to master first, then the mastered', (
      tester,
    ) async {
      await openBank(tester, size: bankTall);
      final listed = _listed(tester);
      expect(listed, hasLength(38));
      expect(listed.take(26).map((e) => e.isMastered), everyElement(isFalse));
      expect(listed.skip(26).map((e) => e.isMastered), everyElement(isTrue));
      expect(
        find.descendant(
          of: _rows.last,
          matching: find.textContaining('Mastered'),
        ),
        findsOneWidget,
        reason: 'a mastered row says so',
      );
    });

    testWidgets('matches the design geometry at 428', (tester) async {
      await openBank(tester);
      const near = 0.5;
      // Spec 127: padding 16 around, gap 16 between the parts.
      final card = tester.getRect(find.byType(MistakeSummaryCard));
      expect(card.left, closeTo(16, near));
      expect(card.width, closeTo(396, near));
      expect(card.top, closeTo(48 + 16, near), reason: 'under the 48 bar');
      expect(card.height, closeTo(160, near), reason: 'Frame 1149 is 160');

      // Four chips, 36 high, sharing the width, 16 apart.
      final chips = [for (final code in _allChips) tester.getRect(_chip(code))];
      expect(chips.first.top, closeTo(card.bottom + 16, near));
      for (var i = 0; i < chips.length; i++) {
        expect(chips[i].height, closeTo(36, near), reason: 'chip $i');
        expect(chips[i].width, closeTo((396 - 3 * 16) / 4, near));
        if (i > 0) {
          expect(chips[i].left - chips[i - 1].right, closeTo(16, near));
        }
      }
      expect(chips.last.right, closeTo(428 - 16, near));

      // Rows: 64 high, 16 apart.
      final first = tester.getRect(_rows.at(0));
      final second = tester.getRect(_rows.at(1));
      expect(first.top, closeTo(chips.first.bottom + 16, near));
      expect(first.height, closeTo(64, near));
      expect(first.width, closeTo(396, near));
      expect(second.top - first.bottom, closeTo(16, near));

      // The button: 48 high, 28 in from the edges, 28 above the bottom.
      final button = tester.getRect(_practice);
      expect(button.height, closeTo(48, near));
      expect(button.left, closeTo(28, near));
      expect(button.right, closeTo(428 - 28, near));
      expect(button.bottom, closeTo(926 - 28, near));
    });

    testWidgets('keeps the button above the system navigation bar', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(bottom: 72);
      addTearDown(tester.view.resetPadding);
      await openBank(tester);
      expect(
        tester.getRect(_practice).bottom,
        closeTo(926 - 24 - 28, 0.5),
        reason: 'the 24 dp inset is cleared',
      );
    });
  });

  group('MistakeBankScreen (127): the first load', () {
    testWidgets('shows a loader first, with the bar above it', (tester) async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({1: gate});
      await openBankLoading(tester, mistakes: mistakes);
      expect(find.byType(AppLoader), findsOneWidget);
      expect(find.text('Mistake Bank'), findsOneWidget);
      expect(find.byType(MistakeSummaryCard), findsNothing);
      expect(_practice, findsNothing);
      expect(find.byType(ErrorState), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppLoader), findsNothing);
      expect(find.text('38 questions'), findsOneWidget);
    });

    testWidgets('an empty bank shows an empty state and nothing else', (
      tester,
    ) async {
      await openBank(tester, config: emptyConfig);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No missed questions yet'), findsOneWidget);
      expect(
        find.text('Questions you miss in a quiz will be saved here.'),
        findsOneWidget,
      );
      expect(
        find.text('Mistake Bank'),
        findsOneWidget,
        reason: 'the bar stays',
      );
      expect(find.byType(MistakeSummaryCard), findsNothing);
      expect(find.byType(MistakeClassFilter), findsNothing);
      expect(_rows, findsNothing);
      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets('an error shows the error state under the bar', (tester) async {
      await openBank(tester, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(
        find.text('Mistake Bank'),
        findsOneWidget,
        reason: 'the bar stays',
      );
      expect(find.byType(MistakeSummaryCard), findsNothing);
      expect(find.byType(MistakeClassFilter), findsNothing);
      expect(_practice, findsNothing);
    });

    testWidgets('Try again asks again, and fails again with the error', (
      tester,
    ) async {
      await openBank(tester, config: errorConfig);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.byType(AppLoader), findsNothing);
    });

    testWidgets('Try again shows a loader, then the bank', (tester) async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchSummary = (call) async {
          if (call == 1) throw stubFailure;
          await gate.future;
        };
      await openBank(tester, mistakes: mistakes);
      expect(find.byType(ErrorState), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(find.byType(AppLoader), findsOneWidget);
      expect(find.byType(ErrorState), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsNothing);
      expect(find.text('38 questions'), findsOneWidget);
      expect(_chosen(tester), isNull);
      expect(mistakes.summaryCalls, 2);
      expect(mistakes.listCalls, [null, null]);
    });

    testWidgets('a failed list alone shows the error too', (tester) async {
      final mistakes = StubMistakes()..beforeFetchMistakes = failListCalls({1});
      await openBank(tester, mistakes: mistakes);
      expect(find.byType(ErrorState), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsNothing);
      expect(_rows, findsWidgets);
    });
  });

  group('MistakeBankScreen (127): the class chips', () {
    testWidgets('a chip lists the questions of its class under the chips', (
      tester,
    ) async {
      final mistakes = StubMistakes();
      await openBank(tester, mistakes: mistakes, size: bankTall);
      expect(_listed(tester), hasLength(38));

      await _choose(tester, 'ITE13');
      expect(_chosen(tester), 'ITE13');
      var listed = _listed(tester);
      expect(listed, hasLength(14));
      expect(listed.map((e) => e.classCode).toSet(), {'ITE13'});
      // The design's three ITE13 rows lead, in the design's order.
      expect(
        [for (final e in listed.take(3)) e.prompt],
        [
          'What does RAM stand for?',
          'List four functions of a computer',
          'Convert binary 1011 to decimal',
        ],
      );
      // The page around the list stays as it was.
      expect(find.text('38 questions'), findsOneWidget);
      expect(find.text('12 of 38 mastered'), findsOneWidget);
      expect(_practiceButton(tester).onPressed, isNotNull);
      expect(mistakes.listCalls, [null, 'ITE13']);
      expect(mistakes.summaryCalls, 1, reason: 'the summary is not reloaded');

      await _choose(tester, 'CSC126');
      expect(_chosen(tester), 'CSC126');
      listed = _listed(tester);
      expect(listed, hasLength(12));
      expect(listed.map((e) => e.classCode).toSet(), {'CSC126'});
      expect(listed.first.prompt, 'Explain the if–else syntax in C');

      await _choose(tester, 'IS109');
      listed = _listed(tester);
      expect(listed, hasLength(12));
      expect(listed.map((e) => e.classCode).toSet(), {'IS109'});

      await _choose(tester, null);
      expect(_chosen(tester), isNull);
      expect(_listed(tester), hasLength(38));
      expect(mistakes.listCalls, [null, 'ITE13', 'CSC126', 'IS109', null]);
    });

    testWidgets('tapping the chosen chip does not ask again', (tester) async {
      final mistakes = StubMistakes();
      await openBank(tester, mistakes: mistakes);
      await _choose(tester, null);
      await _choose(tester, 'IS109');
      await _choose(tester, 'IS109');
      expect(mistakes.listCalls, [null, 'IS109']);
    });

    testWidgets('a loader stands in for the list while a class loads', (
      tester,
    ) async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({2: gate});
      await openBank(tester, mistakes: mistakes);

      await _chooseWhileLoading(tester, 'ITE13');
      expect(find.byType(AppLoader), findsOneWidget);
      expect(_rows, findsNothing, reason: 'the old list is gone');
      expect(_chosen(tester), 'ITE13', reason: 'the chip shows at once');
      // Under the chips, with the summary above and the button below.
      expect(find.byType(MistakeSummaryCard), findsOneWidget);
      expect(_practiceButton(tester).onPressed, isNotNull);
      expect(
        tester.getRect(find.byType(AppLoader)).top,
        greaterThan(tester.getRect(_chip('ITE13')).bottom),
      );

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppLoader), findsNothing);
      expect(_rows, findsWidgets);
      expect(_listed(tester).map((e) => e.classCode).toSet(), {'ITE13'});
    });

    testWidgets('a failed list shows its own error, the chips stay', (
      tester,
    ) async {
      final mistakes = StubMistakes()..beforeFetchMistakes = failListCalls({2});
      await openBank(tester, mistakes: mistakes);

      await _choose(tester, 'ITE13');
      expect(find.byType(ErrorState), findsOneWidget);
      expect(_rows, findsNothing);
      expect(_chosen(tester), 'ITE13');
      // Only the list failed: the summary, the chips and the button are there.
      expect(find.text('38 questions'), findsOneWidget);
      for (final code in _allChips) {
        expect(_chip(code), findsOneWidget, reason: '${code ?? 'All'} chip');
      }
      expect(_practiceButton(tester).onPressed, isNotNull);
      expect(
        tester.getRect(find.byType(ErrorState)).top,
        greaterThan(tester.getRect(_chip('ITE13')).bottom),
        reason: 'under the chips',
      );

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsNothing);
      expect(_listed(tester).map((e) => e.classCode).toSet(), {'ITE13'});
      expect(mistakes.listCalls, [null, 'ITE13', 'ITE13']);
      expect(mistakes.summaryCalls, 1);
    });

    testWidgets('another chip can be chosen while the list shows an error', (
      tester,
    ) async {
      final mistakes = StubMistakes()..beforeFetchMistakes = failListCalls({2});
      await openBank(tester, mistakes: mistakes);
      await _choose(tester, 'ITE13');
      expect(find.byType(ErrorState), findsOneWidget);

      await _choose(tester, 'IS109');
      expect(find.byType(ErrorState), findsNothing);
      expect(_chosen(tester), 'IS109');
      expect(_listed(tester).map((e) => e.classCode).toSet(), {'IS109'});
    });

    testWidgets('a retry that is held shows the loader again', (tester) async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = (call, classCode) async {
          if (call == 2) throw stubFailure;
          if (call == 3) await gate.future;
        };
      await openBank(tester, mistakes: mistakes);
      await _choose(tester, 'ITE13');
      expect(find.byType(ErrorState), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(find.byType(ErrorState), findsNothing);
      expect(find.byType(AppLoader), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(_rows, findsWidgets);
    });

    testWidgets('an older, slower list does not replace the newest chip', (
      tester,
    ) async {
      final slow = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({2: slow});
      await openBank(tester, mistakes: mistakes, size: bankTall);

      await _chooseWhileLoading(tester, 'ITE13'); // held
      await _choose(tester, 'CSC126'); // answers at once
      expect(_chosen(tester), 'CSC126');
      expect(_listed(tester), hasLength(12));

      // The ITE13 list comes in last.
      slow.complete();
      await tester.pumpAndSettle();
      expect(_chosen(tester), 'CSC126');
      expect(_listed(tester), hasLength(12));
      expect(_listed(tester).map((e) => e.classCode).toSet(), {'CSC126'});
      expect(find.byType(AppLoader), findsNothing);
    });

    testWidgets('an older, slower failure does not show over the newest list', (
      tester,
    ) async {
      final slow = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({2: slow});
      await openBank(tester, mistakes: mistakes);

      await _chooseWhileLoading(tester, 'ITE13'); // held
      await _choose(tester, 'IS109');
      slow.completeError(stubFailure);
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsNothing);
      expect(_listed(tester).map((e) => e.classCode).toSet(), {'IS109'});
    });

    testWidgets('a chip with no questions says so in the list\'s place', (
      tester,
    ) async {
      final mistakes = StubMistakes();
      await openBank(tester, mistakes: mistakes);
      mistakes.entries.removeWhere((e) => e.classCode == 'IS109');

      await _choose(tester, 'IS109');
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No missed questions in IS109'), findsOneWidget);
      expect(_rows, findsNothing);
      // The page around it stays, chips included.
      expect(_chosen(tester), 'IS109');
      expect(find.byType(MistakeSummaryCard), findsOneWidget);
      expect(_practice, findsOneWidget);

      await _choose(tester, null);
      expect(find.byType(EmptyState), findsNothing);
      expect(_rows, findsWidgets);
    });

    testWidgets('All with nothing left says there are no missed questions', (
      tester,
    ) async {
      final mistakes = StubMistakes();
      await openBank(tester, mistakes: mistakes);
      await _choose(tester, 'IS109');
      mistakes.entries.clear(); // the bank is emptied meanwhile

      await _choose(tester, null);
      expect(_chosen(tester), isNull);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No missed questions yet'), findsOneWidget);
      expect(find.textContaining('in IS109'), findsNothing);
      expect(find.textContaining('this class'), findsNothing);
      expect(_rows, findsNothing);
    });
  });

  group('MistakeBankScreen (127): practising', () {
    testWidgets('the button is off when every question is mastered', (
      tester,
    ) async {
      final mistakes = StubMistakes(
        entries: [
          mastered('a', 'Name two output devices', 'ITE13'),
          mastered('b', 'What is a loop used for?', 'CSC126'),
        ],
      );
      await openBank(tester, mistakes: mistakes);
      expect(find.text('2 questions'), findsOneWidget);
      expect(find.text('2 of 2 mastered'), findsOneWidget);
      expect(find.text('All mastered'), findsOneWidget);
      expect(find.text('Waiting to be mastered'), findsNothing);
      expect(_practiceButton(tester).onPressed, isNull);

      await tester.tap(_practice, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(ComingSoonScreen), findsNothing);
      // The rows say mastered, with a check in place of the book.
      expect(find.text('ITE13 · Mastered'), findsOneWidget);
      expect(find.text('CSC126 · Mastered'), findsOneWidget);
    });

    testWidgets('one question left keeps the button on', (tester) async {
      final mistakes = StubMistakes(
        entries: [
          mastered('a', 'Name two output devices', 'ITE13'),
          due('b', 'What is a loop used for?', 'CSC126', missed: 4),
        ],
      );
      await openBank(tester, mistakes: mistakes);
      expect(find.text('Waiting to be mastered'), findsOneWidget);
      expect(find.text('1 of 2 mastered'), findsOneWidget);
      expect(_practiceButton(tester).onPressed, isNotNull);
    });

    testWidgets('counts and lines read in the singular for one', (
      tester,
    ) async {
      final mistakes = StubMistakes(
        entries: [due('a', 'What does CPU stand for?', 'ITE13')],
      );
      await openBank(tester, mistakes: mistakes);
      expect(find.text('1 question'), findsOneWidget);
      expect(find.text('0 of 1 mastered'), findsOneWidget);
      expect(find.text('ITE13 · Missed 1 time'), findsOneWidget);
      // One class: All and its chip.
      expect(tester.widgetList(find.byType(AppChip)), hasLength(2));
    });

    testWidgets('a row opens its question', (tester) async {
      await openBank(tester);
      final entry = tester.widget<MistakeRow>(_rows.at(1)).entry;
      await tester.tap(_rows.at(1));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.mistakeQuestion(entry.questionId));
      expect(
        tester
            .widget<MistakeQuestionScreen>(find.byType(MistakeQuestionScreen))
            .questionId,
        entry.questionId,
      );
      expect(find.text(entry.prompt), findsOneWidget);

      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(find.byType(MistakeQuestionScreen), findsNothing);
      expect(_rows, findsWidgets);
    });

    testWidgets('the chip chosen is kept when the page comes back', (
      tester,
    ) async {
      await openBank(tester);
      await _choose(tester, 'ITE13');
      await tester.tap(_practice);
      await tester.pumpAndSettle();
      expect(location(tester), startsWith(_runPrefix));
      await tester.tap(_back);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(LeaveGameSheet.leaveKey));
      await tester.pumpAndSettle();
      expect(_chosen(tester), 'ITE13');
    });

    testWidgets('"Practice due mistakes" opens practice on the due '
        'questions (QS4)', (tester) async {
      await openBank(tester);
      await tester.tap(_practice);
      await tester.pumpAndSettle();

      // The sample bank's one question with answers saved: the RAM one.
      expect(location(tester), startsWith(_runPrefix));
      expect(find.byType(QuestionScreen), findsOneWidget);
      expect(find.text('Practice question 1'), findsOneWidget);
      expect(find.text(QuestionHeader.practiceLabel), findsOneWidget);
      expect(find.text('ITE13 · MISSED 3 TIMES'), findsOneWidget);
      expect(find.text('What does RAM stand for?'), findsOneWidget);
      for (final option in [
        'Read Access Memory',
        'Rapid Application Module',
        'Random Access Memory',
        'Read-Only Application Memory',
      ]) {
        expect(find.text(option), findsOneWidget, reason: option);
      }

      // Back (and Leave) returns to the bank, still loaded.
      await tester.tap(_back);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(LeaveGameSheet.leaveKey));
      await tester.pumpAndSettle();
      expect(find.byType(QuestionScreen), findsNothing);
      expect(location(tester), Routes.mistakeBank);
      expect(find.text('38 questions'), findsOneWidget);
      expect(find.byType(AppAlert), findsNothing);
    });

    testWidgets('a class without answers to practise with says so, until '
        'another class is chosen', (tester) async {
      await openBank(tester);
      await _choose(tester, 'CSC126');
      await tester.tap(_practice);
      await tester.pumpAndSettle();

      expect(location(tester), Routes.mistakeBank);
      final notice = tester.widget<AppAlert>(find.byType(AppAlert));
      expect(notice.tone, AppAlertTone.info);
      expect(find.text(MistakePracticeStarter.nothingTitle), findsOneWidget);
      expect(find.text('Nothing to practise yet'), findsOneWidget);
      expect(find.text(MistakePracticeStarter.nothingMessage), findsOneWidget);
      expect(_practiceButton(tester).onPressed, isNotNull);

      await _choose(tester, 'ITE13');
      expect(find.byType(AppAlert), findsNothing);
      await tester.tap(_practice);
      await tester.pumpAndSettle();
      expect(location(tester), startsWith(_runPrefix));
    });

    testWidgets('a failed start says so, and the button tries again', (
      tester,
    ) async {
      late _FlakyPractice attempts;
      await openBank(
        tester,
        overrides: [
          attemptRepositoryProvider.overrideWith(
            (ref) => attempts = _FlakyPractice(ref),
          ),
        ],
      );
      await tester.tap(_practice);
      await tester.pumpAndSettle();

      expect(attempts.starts, 1);
      expect(location(tester), Routes.mistakeBank);
      final notice = tester.widget<AppAlert>(find.byType(AppAlert));
      expect(notice.tone, AppAlertTone.error);
      expect(find.text("Couldn't start practice"), findsOneWidget);
      expect(find.text('Check your connection and try again.'), findsOneWidget);
      expect(_practiceButton(tester).onPressed, isNotNull);

      attempts.fail = false;
      await tester.tap(_practice);
      await tester.pumpAndSettle();
      expect(attempts.starts, 2);
      expect(location(tester), startsWith(_runPrefix));
      expect(find.text('Practice question 1'), findsOneWidget);

      // The notice went with the start that worked.
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsNothing);
    });

    testWidgets('the button waits while a session starts: a double tap '
        'starts one', (tester) async {
      late _FlakyPractice attempts;
      final gate = Completer<void>();
      await openBank(
        tester,
        overrides: [
          attemptRepositoryProvider.overrideWith(
            (ref) => attempts = _FlakyPractice(ref)
              ..fail = false
              ..hold = gate,
          ),
        ],
      );
      await tester.tap(_practice);
      await tester.pump();
      expect(_practiceButton(tester).onPressed, isNull);
      await tester.tap(_practice, warnIfMissed: false);
      await tester.pump();
      expect(attempts.starts, 1);
      expect(location(tester), Routes.mistakeBank);

      gate.complete();
      await tester.pumpAndSettle();
      expect(attempts.starts, 1);
      expect(location(tester), startsWith(_runPrefix));
      expect(find.byType(QuestionScreen), findsOneWidget);
    });

    testWidgets('a start that ends after the bank is gone opens nothing', (
      tester,
    ) async {
      final gate = Completer<void>();
      await openBank(
        tester,
        overrides: [
          attemptRepositoryProvider.overrideWith(
            (ref) => _FlakyPractice(ref)
              ..fail = false
              ..hold = gate,
          ),
        ],
      );
      await tester.tap(_practice);
      await tester.pump();
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);

      gate.complete();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
      expect(find.byType(QuestionScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('MistakeBankScreen (127): leaving', () {
    testWidgets('Back pops to the page the bank was opened from', (
      tester,
    ) async {
      await openBank(tester);
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(find.byType(MistakeBankScreen), findsNothing);
      expect(location(tester), Routes.home);
    });

    testWidgets('Back after a deep link lands on the Play tab', (tester) async {
      await pumpHome(tester);
      router(tester).go(Routes.mistakeBank);
      await tester.pumpAndSettle();
      expect(find.byType(MistakeBankScreen), findsOneWidget);

      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(find.byType(MistakeBankScreen), findsNothing);
      expect(location(tester), Routes.play);
    });

    testWidgets('Back with a page under it pops to that page', (tester) async {
      await openBankInRouter(tester);
      expect(find.byType(MistakeBankScreen), findsOneWidget);
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(find.text('start'), findsOneWidget);
      expect(find.text('play'), findsNothing);
    });

    testWidgets('Back with nothing under it goes to the Play tab', (
      tester,
    ) async {
      final router = await openBankInRouter(tester, deepLink: true);
      expect(router.canPop(), isFalse);
      expect(find.byType(MistakeBankScreen), findsOneWidget);
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(find.text('play'), findsOneWidget);
      expect(find.byType(MistakeBankScreen), findsNothing);
    });

    testWidgets('leaving while the first load runs does not throw', (
      tester,
    ) async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({1: gate});
      await openBankLoading(tester, mistakes: mistakes);
      expect(find.byType(AppLoader), findsOneWidget);

      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(find.byType(MistakeBankScreen), findsNothing);
      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(location(tester), Routes.home);
    });

    testWidgets('leaving while a class loads does not throw', (tester) async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({2: gate});
      await openBank(tester, mistakes: mistakes);
      await _chooseWhileLoading(tester, 'ITE13');
      expect(find.byType(AppLoader), findsOneWidget);

      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(find.byType(MistakeBankScreen), findsNothing);
      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('leaving while a class fails late does not throw', (
      tester,
    ) async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({2: gate});
      await openBank(tester, mistakes: mistakes);
      await _chooseWhileLoading(tester, 'ITE13');

      await tester.tap(_back);
      await tester.pumpAndSettle();
      gate.completeError(stubFailure);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('leaving while Try again runs does not throw', (tester) async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = (call, classCode) async {
          if (call == 1) throw stubFailure;
          if (call == 2) await gate.future;
        };
      await openBank(tester, mistakes: mistakes);
      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(find.byType(AppLoader), findsOneWidget);

      await tester.tap(_back);
      await tester.pumpAndSettle();
      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('leaving, then opening again loads the bank anew', (
      tester,
    ) async {
      final mistakes = StubMistakes();
      await openBank(tester, mistakes: mistakes);
      await _choose(tester, 'ITE13');
      await tester.tap(_back);
      await tester.pumpAndSettle();

      unawaited(router(tester).push(Routes.mistakeBank));
      await tester.pumpAndSettle();
      expect(_chosen(tester), isNull, reason: 'a fresh page: All');
      expect(mistakes.listCalls, [null, 'ITE13', null]);
      expect(mistakes.summaryCalls, 2);
    });
  });

  group('MistakeBankScreen (127): screen readers', () {
    testWidgets('a row is one button that reads both lines', (tester) async {
      final handle = tester.ensureSemantics();
      await openBank(tester);
      final (prompt, line) = designRows.first;
      expect(
        tester.getSemantics(_rows.first),
        isSemantics(
          label: '$prompt\n$line',
          isButton: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  });

  group('MistakeBankScreen (127): layout', () {
    // The bank alone, so a layout failure is this screen's and not Home's.
    for (final size in bankSizes) {
      for (final scale in [1.0, largeText]) {
        final where =
            '${size.width.toInt()}×${size.height.toInt()}, text ×$scale';

        testWidgets('the bank does not overflow at $where', (tester) async {
          await openBankInRouter(
            tester,
            deepLink: true,
            size: size,
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
          expect(_chosen(tester), isNull);
          // The button stays on screen, whatever the text size.
          final button = tester.getRect(_practice);
          expect(button.bottom, lessThanOrEqualTo(size.height));
          expect(button.left, greaterThanOrEqualTo(0));
          expect(button.right, lessThanOrEqualTo(size.width));

          // Choosing each chip stays within the screen too.
          for (final code in sampleClassCodes) {
            await _choose(tester, code);
            expect(tester.takeException(), isNull, reason: code);
            expect(_chosen(tester), code);
          }
        });

        testWidgets('the empty state fits at $where', (tester) async {
          await openBankInRouter(
            tester,
            deepLink: true,
            size: size,
            textScale: scale,
            config: emptyConfig,
          );
          expect(find.byType(EmptyState), findsOneWidget);
          expect(tester.takeException(), isNull);
        });

        testWidgets('the start notices fit over the button at $where', (
          tester,
        ) async {
          late _FlakyPractice attempts;
          await openBank(
            tester,
            size: size,
            textScale: scale,
            overrides: [
              attemptRepositoryProvider.overrideWith(
                (ref) => attempts = _FlakyPractice(ref),
              ),
            ],
          );
          // A failed start, then a class without answers to practise with.
          await tester.tap(_practice);
          await tester.pumpAndSettle();
          expect(find.text(MistakePracticeStarter.failureTitle), findsOne);
          _expectNoticeOverButton(tester, size);

          attempts.fail = false;
          await _choose(tester, 'CSC126');
          await tester.tap(_practice);
          await tester.pumpAndSettle();
          expect(find.text(MistakePracticeStarter.nothingTitle), findsOne);
          _expectNoticeOverButton(tester, size);
        });

        testWidgets('the error state fits at $where', (tester) async {
          await openBankInRouter(
            tester,
            deepLink: true,
            size: size,
            textScale: scale,
            config: errorConfig,
          );
          expect(find.byType(ErrorState), findsOneWidget);
          expect(tester.takeException(), isNull);
        });

        testWidgets('the first-load loader fits at $where', (tester) async {
          final gate = Completer<void>();
          final mistakes = StubMistakes()
            ..beforeFetchMistakes = holdListCalls({1: gate});
          await openBankInRouter(
            tester,
            deepLink: true,
            size: size,
            textScale: scale,
            mistakes: mistakes,
            settle: false,
          );
          expect(find.byType(AppLoader), findsOneWidget);
          expect(tester.takeException(), isNull);
          gate.complete();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });

        testWidgets('the list states fit at $where', (tester) async {
          final gate = Completer<void>();
          final mistakes = StubMistakes()
            ..beforeFetchMistakes = (call, classCode) async {
              if (call == 2) await gate.future; // loading
              if (call == 3) throw stubFailure; // failed
            };
          await openBankInRouter(
            tester,
            deepLink: true,
            size: size,
            textScale: scale,
            mistakes: mistakes,
          );

          await _chooseWhileLoading(tester, 'ITE13');
          expect(find.byType(AppLoader), findsOneWidget);
          expect(tester.takeException(), isNull);

          gate.complete();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await _choose(tester, 'CSC126');
          expect(find.byType(ErrorState), findsOneWidget);
          expect(tester.takeException(), isNull);

          mistakes.entries.removeWhere((e) => e.classCode == 'IS109');
          await _choose(tester, 'IS109');
          expect(find.byType(EmptyState), findsOneWidget);
          expect(tester.takeException(), isNull);
          expect(
            tester.getRect(_practice).bottom,
            lessThanOrEqualTo(size.height),
          );
        });

        testWidgets('a long question takes two lines, then is cut at $where', (
          tester,
        ) async {
          const long =
              'Explain in your own words why a computer needs both a fast, '
              'small memory and a slow, large storage, and give an example '
              'of each one';
          final mistakes = StubMistakes(
            entries: [due('long', long, 'ITE13', missed: 12)],
          );
          await openBankInRouter(
            tester,
            deepLink: true,
            size: size,
            textScale: scale,
            mistakes: mistakes,
          );
          expect(tester.takeException(), isNull);
          expect(_cut(tester, long), isTrue, reason: 'cut after two lines');
          // Padding 12 + 12, two lines of 24, then the 16 line, all scaled.
          expect(
            tester.getRect(_rows).height,
            closeTo(12 + 12 + (2 * 24 + 16) * scale, 0.5),
          );
          expect(find.text('ITE13 · Missed 12 times'), findsOneWidget);
        });
      }
    }

    testWidgets('the chips share the width at 428, and need no scroll', (
      tester,
    ) async {
      await openBankInRouter(tester, deepLink: true);
      expect(
        find.descendant(
          of: find.byType(MistakeClassFilter),
          matching: find.byType(SingleChildScrollView),
        ),
        findsNothing,
        reason: 'no sideways scroll',
      );
      final widths = [
        for (final code in _allChips) tester.getRect(_chip(code)).width,
      ];
      expect(widths, everyElement(closeTo((396 - 3 * 16) / 4, 0.5)));
    });

    testWidgets('the chips share the width by their labels at 360', (
      tester,
    ) async {
      await openBankInRouter(
        tester,
        deepLink: true,
        size: const Size(360, 640),
      );
      final widths = {
        for (final code in _allChips) code: tester.getRect(_chip(code)).width,
      };
      // 328 across, 8 apart: they fill the row.
      expect(widths.values.reduce((a, b) => a + b) + 3 * 8, closeTo(328, 0.5));
      expect(tester.getRect(_chip(null)).left, closeTo(16, 0.5));
      expect(tester.getRect(_chip('IS109')).right, closeTo(360 - 16, 0.5));
      // The longest code gets the widest chip, All the narrowest.
      expect(widths['CSC126'], greaterThan(widths['IS109']!));
      expect(widths['IS109'], greaterThan(widths['ITE13']!));
      expect(widths['ITE13']!, greaterThan(widths[null]!));
      expect(
        find.descendant(
          of: find.byType(MistakeClassFilter),
          matching: find.byType(SingleChildScrollView),
        ),
        findsNothing,
        reason: 'no sideways scroll',
      );
    });

    testWidgets('the chips scroll sideways when they cannot fit, at 360 ×1.3', (
      tester,
    ) async {
      await openBankInRouter(
        tester,
        deepLink: true,
        size: const Size(360, 640),
        textScale: largeText,
      );
      expect(
        find.descendant(
          of: find.byType(MistakeClassFilter),
          matching: find.byType(SingleChildScrollView),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      // The last chip can be reached and chosen.
      await _choose(tester, 'IS109');
      expect(tester.getRect(_chip('IS109')).right, lessThanOrEqualTo(360));
      expect(_chosen(tester), 'IS109');
    });

    testWidgets('many classes scroll the chips, and each can be chosen', (
      tester,
    ) async {
      final codes = [for (var i = 1; i <= 9; i++) 'CLASS${100 + i}'];
      final mistakes = StubMistakes(
        entries: [
          for (final code in codes) due('q-$code', 'Question of $code', code),
        ],
      );
      await openBankInRouter(
        tester,
        deepLink: true,
        size: const Size(360, 640),
        mistakes: mistakes,
      );
      expect(tester.takeException(), isNull);
      final last = find.byKey(MistakeClassFilter.chipKey(codes.last));
      await tester.ensureVisible(last);
      await tester.tap(last);
      await tester.pumpAndSettle();
      expect(mistakes.listCalls, [null, codes.last]);
      expect(find.text('Question of ${codes.last}'), findsOneWidget);
    });
  });
}
