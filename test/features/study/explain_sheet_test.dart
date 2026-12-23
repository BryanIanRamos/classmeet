import 'dart:async';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/data/fakes/fake_ai_repository.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/reader.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/ai_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/profile/application/profile_providers.dart';
import 'package:classmeet/features/study/presentation/screens/reader_notes_screen.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:classmeet/features/study/presentation/screens/worked_example_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/explain_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import 'reader_test_helpers.dart';

const _sentence = 'input–process–output cycle.';

/// An AI repository that records its requests and answers after [delay]
/// through [answer] (the sample one when null), or fails while [fail] is set.
class _Ai implements AiRepository {
  _Ai(this.inner);

  final AiRepository inner;
  final asked =
      <({ExplainAction action, ExplainLanguage language, bool simpler})>[];
  bool fail = false;
  Duration delay = Duration.zero;

  @override
  Future<Explanation> explain({
    required String materialId,
    required String text,
    ExplainAction action = ExplainAction.explain,
    ExplainLanguage language = ExplainLanguage.english,
    bool simpler = false,
  }) async {
    asked.add((action: action, language: language, simpler: simpler));
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (fail) throw const RepositoryException('Not enough talons');
    return inner.explain(
      materialId: materialId,
      text: text,
      action: action,
      language: language,
      simpler: simpler,
    );
  }
}

/// Opens the week-1 reader, picks the highlighted sentence and taps [action].
Future<_Ai> _openSheet(
  WidgetTester tester, {
  ExplainAction action = ExplainAction.explain,
  Size size = const Size(428, 926),
  void Function(_Ai ai)? setUp,
  List<Override> overrides = const [],
}) async {
  late _Ai ai;
  final all = <Override>[
    ...overrides,
    aiRepositoryProvider.overrideWith((ref) {
      ai = _Ai(
        FakeAiRepository(
          FakeConfig.instant,
          wallet: ref.watch(walletRepositoryProvider),
        ),
      );
      setUp?.call(ai);
      return ai;
    }),
  ];
  await pumpHome(
    tester,
    size: size,
    location: Routes.reader('week-1'),
    overrides: all,
  );
  await tester.tapOnText(find.textRange.ofSubstring(_sentence));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey('reader-toolbar-${action.name}')));
  await tester.pumpAndSettle();
  return ai;
}

void main() {
  group('explain sheet (91)', () {
    testWidgets('explains the sentence and spends a talon', (tester) async {
      final ai = await _openSheet(tester);
      expect(find.byType(ExplainSheet), findsOneWidget);
      expect(find.text('Explain simply'), findsOneWidget);
      expect(
        find.textContaining('A computer is an electronic machine that '),
        findsOneWidget,
      );
      expect(
        find.text('Based on your Week 1: Computer Basics Reviewer'),
        findsOneWidget,
      );
      for (final label in ['English', 'Tagalog', 'Taglish']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Give an example'), findsOneWidget);
      expect(find.text('Even simpler'), findsOneWidget);
      expect(find.text('Save to notes'), findsOneWidget);
      expect(find.text('Uses 1 talon credit · 23 left'), findsOneWidget);
      expect(ai.asked.single.action, ExplainAction.explain);
      expect(
        container(tester).read(walletProvider).value?.talons,
        23,
        reason: 'the wallet is refreshed for Home too',
      );
    });

    testWidgets('the sheet can still ask for an AI example', (tester) async {
      // Nothing in the app opens the sheet on Example any more (CS11), but
      // showExplainSheet still takes the action.
      await pumpHome(tester, location: Routes.reader('week-1'));
      final context = tester.element(find.byType(ReaderScreen));
      unawaited(
        showExplainSheet(
          context,
          materialId: 'week-1',
          text: _sentence,
          action: ExplainAction.example,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Example: when you type'), findsOneWidget);
    });

    testWidgets('a language chip asks again in that language', (tester) async {
      final ai = await _openSheet(tester);
      await tester.tap(find.text('Tagalog'));
      await tester.pumpAndSettle();
      expect(ai.asked.last.language, ExplainLanguage.tagalog);
      expect(find.textContaining('Ang computer ay'), findsOneWidget);
      expect(find.text('Uses 1 talon credit · 22 left'), findsOneWidget);
      // The chosen chip again asks nothing.
      await tester.tap(find.text('Tagalog'));
      await tester.pumpAndSettle();
      expect(ai.asked, hasLength(2));
    });

    testWidgets('Give an example opens the worked example (CS11)', (
      tester,
    ) async {
      final ai = await _openSheet(tester);
      await tester.tap(find.text('Give an example'));
      await tester.pumpAndSettle();
      expect(ai.asked, hasLength(1), reason: 'no AI example is asked for');
      expect(find.byType(ExplainSheet), findsNothing);
      expect(find.byType(WorkedExampleScreen), findsOneWidget);
      expect(location(tester), Routes.readerExample('week-1'));
      // Back to reader lands on the reader under it.
      await tester.tap(find.text(WorkedExampleScreen.backLabel));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.reader('week-1'));
    });

    testWidgets('Even simpler asks again', (tester) async {
      final ai = await _openSheet(tester);
      await tester.tap(find.text('Even simpler'));
      await tester.pumpAndSettle();
      expect(ai.asked.last.simpler, isTrue);
      expect(
        find.text(
          'A computer takes in information, works on it, and gives you an '
          'answer.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a double tap asks once', (tester) async {
      final ai = await _openSheet(
        tester,
        setUp: (ai) => ai.delay = const Duration(milliseconds: 200),
      );
      expect(ai.asked, hasLength(1));
      await tester.tap(find.text('Even simpler'));
      await tester.pump();
      // Busy: the buttons wait.
      final button = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Give an example'),
      );
      expect(button.onPressed, isNull);
      await tester.tap(find.text('Tagalog'));
      await tester.pumpAndSettle();
      expect(ai.asked, hasLength(2));
    });

    testWidgets('a failed request shows a notice and can be retried', (
      tester,
    ) async {
      late _Ai ai;
      await _openSheet(tester, setUp: (a) => ai = a..fail = true);
      expect(find.text('Could not explain this'), findsOneWidget);
      ai.fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Could not explain this'), findsNothing);
      expect(
        find.textContaining('A computer is an electronic machine that '),
        findsOneWidget,
      );
    });

    testWidgets('Save to notes keeps the answer and opens the notes', (
      tester,
    ) async {
      await _openSheet(tester);
      await tester.tap(find.byKey(ExplainSheet.saveKey));
      await tester.pumpAndSettle();
      expect(find.byType(ExplainSheet), findsNothing);
      expect(location(tester), Routes.readerNotes('week-1'));
      expect(find.byType(ReaderNotesScreen), findsOneWidget);
      expect(find.textContaining(_sentence), findsOneWidget);
      expect(find.text(ReaderNotesScreen.countOf(1)), findsOneWidget);
    });

    testWidgets('a failed save stays on the sheet and says so', (tester) async {
      await _openSheet(
        tester,
        overrides: [
          readerRepositoryProvider.overrideWithValue(
            TestReaderRepository(
              onSaveNote: (_, _) =>
                  Future.error(const RepositoryException('offline')),
            ),
          ),
        ],
      );
      await tester.tap(find.byKey(ExplainSheet.saveKey));
      await tester.pumpAndSettle();
      expect(find.byType(ExplainSheet), findsOneWidget);
      expect(find.text(ExplainSheet.saveFailed), findsOneWidget);
    });

    testWidgets('closing the sheet while it loads does not throw', (
      tester,
    ) async {
      await _openSheet(
        tester,
        setUp: (ai) => ai.delay = const Duration(milliseconds: 300),
      );
      await tester.tapAt(const Offset(200, 100));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(find.byType(ExplainSheet), findsNothing);
      expect(container(tester).read(walletProvider).value?.talons, 23);
    });

    for (final size in const [Size(360, 800), Size(428, 926)]) {
      testWidgets('no overflow at ${size.width.round()}', (tester) async {
        await _openSheet(tester, size: size);
        expect(find.text('Save to notes'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  test('costLabel', () {
    expect(ExplainSheet.costLabel(1, 23), 'Uses 1 talon credit · 23 left');
    expect(ExplainSheet.costLabel(2, null), 'Uses 2 talon credits');
  });
}
