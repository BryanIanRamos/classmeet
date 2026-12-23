import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_reader_repository.dart';
import 'package:classmeet/data/models/reader.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/study/presentation/screens/reader_notes_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import '../play/mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// A reviewer's notes (GAP-30).

SavedNote _note(String sentence, int day) => SavedNote(
  materialId: 'week-1',
  sentence: sentence,
  text: 'An explanation of "$sentence" in plain words.',
  language: day.isEven ? ExplainLanguage.taglish : ExplainLanguage.english,
  savedAt: DateTime(2026, 12, day),
);

Future<FakeReaderRepository> _open(
  WidgetTester tester, {
  List<SavedNote> notes = const [],
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
}) async {
  final reader = FakeReaderRepository(config);
  if (config == FakeConfig.instant) {
    for (final note in notes) {
      await reader.saveNote(note);
    }
  }
  useSize(tester, size);
  await pumpHome(
    tester,
    config: config,
    size: size,
    location: Routes.readerNotes('week-1'),
    overrides: [readerRepositoryProvider.overrideWithValue(reader)],
  );
  return reader;
}

void main() {
  test('copy', () {
    expect(ReaderNotesScreen.countOf(1), '1 saved explanation');
    expect(ReaderNotesScreen.countOf(3), '3 saved explanations');
    expect(ReaderNotesScreen.metaOf(_note('a', 22)), 'Taglish · Dec 22');
  });

  testWidgets('none yet', (tester) async {
    await _open(tester);
    expect(find.text(ReaderNotesScreen.title), findsWidgets);
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text(ReaderNotesScreen.countOf(0)), findsOneWidget);
  });

  testWidgets('newest first, and a note can be deleted', (tester) async {
    final reader = await _open(
      tester,
      notes: [_note('First sentence.', 20), _note('Second sentence.', 21)],
    );
    expect(find.text(ReaderNotesScreen.countOf(2)), findsOneWidget);
    final first = tester.getTopLeft(find.text('“Second sentence.”')).dy;
    final second = tester.getTopLeft(find.text('“First sentence.”')).dy;
    expect(first, lessThan(second));

    final newest = (await reader.fetchNotes('week-1')).first;
    await tester.tap(find.byKey(ReaderNotesScreen.deleteKeyOf(newest.id)));
    await tester.pumpAndSettle();
    expect(find.text('“Second sentence.”'), findsNothing);
    expect(find.text(ReaderNotesScreen.countOf(1)), findsOneWidget);
    expect(await reader.fetchNotes('week-1'), hasLength(1));
  });

  testWidgets('the same explanation is kept once', (tester) async {
    final note = _note('Once.', 20);
    await _open(tester, notes: [note, note]);
    expect(find.text('“Once.”'), findsOneWidget);
  });

  testWidgets('a failed load shows the error', (tester) async {
    await _open(
      tester,
      config: const FakeConfig(
        scenario: FakeScenario.error,
        latency: Duration.zero,
      ),
    );
    expect(find.byType(ErrorState), findsOneWidget);
  });

  testWidgets('fits 360 with text ×1.3', (tester) async {
    setTextScale(tester, 1.3);
    await _open(
      tester,
      notes: [
        _note('A long sentence about the input–process–output cycle.', 20),
      ],
      size: const Size(360, 640),
    );
    expect(tester.takeException(), isNull);
  });
}
