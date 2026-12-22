import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_reader_repository.dart';
import 'package:classmeet/data/models/reader.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/reader_repository.dart';
import 'package:classmeet/features/study/application/listen_controller.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/reader_listen_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// Frame 89 shows 02:18 on the second sentence. The sample reader times the
/// sentences by their length, which puts 02:18 on the fourth, so this reader
/// gives the second sentence the time from 01:40 to 02:40 and spreads the
/// others over the rest.
final class _Frame89Reader implements ReaderRepository {
  _Frame89Reader() : _base = FakeReaderRepository(FakeConfig.instant);

  final FakeReaderRepository _base;

  @override
  Future<Transcript> fetchTranscript(String materialId) async {
    final sample = await _base.fetchTranscript(materialId);
    const marks = [Duration(seconds: 100), Duration(seconds: 160)];
    final rest = sample.sentences.length - 2;
    final step = (sample.total - marks[1]).inMicroseconds ~/ rest;
    Duration start(int i) => switch (i) {
      0 => Duration.zero,
      1 => marks[0],
      2 => marks[1],
      _ => marks[1] + Duration(microseconds: step * (i - 2)),
    };
    return sample.copyWith(
      sentences: [
        for (var i = 0; i < sample.sentences.length; i++)
          sample.sentences[i].copyWith(
            start: start(i),
            end: i == sample.sentences.length - 1 ? sample.total : start(i + 1),
          ),
      ],
    );
  }

  @override
  Future<List<ReaderSection>> fetchSections(String materialId) =>
      _base.fetchSections(materialId);

  @override
  Future<List<Highlight>> fetchHighlights(String materialId) =>
      _base.fetchHighlights(materialId);

  @override
  Future<List<SavedNote>> fetchNotes(String materialId) =>
      _base.fetchNotes(materialId);

  @override
  Future<SavedNote> saveNote(SavedNote note) => _base.saveNote(note);

  @override
  Future<void> deleteNote(String noteId) => _base.deleteNote(noteId);

  @override
  Future<Highlight> addHighlight(Highlight highlight) =>
      _base.addHighlight(highlight);

  @override
  Future<ReaderSummary> fetchSummary(String materialId) =>
      _base.fetchSummary(materialId);

  @override
  Future<WorkedExample?> fetchWorkedExample(String materialId) =>
      _base.fetchWorkedExample(materialId);

  @override
  Future<VisualSummary> fetchVisualSummary(String materialId) =>
      _base.fetchVisualSummary(materialId);

  @override
  Future<MindMap> fetchMindMap(String materialId) =>
      _base.fetchMindMap(materialId);
}

final List<Override> _instant = [
  fakeConfigProvider.overrideWithValue(FakeConfig.instant),
];

/// The frame's state: 0.75x, paused at 02:18.
Future<void> _at0218(WidgetTester tester) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(ReaderListenView)),
  );
  container.read(listenControllerProvider('week-1').notifier)
    ..setSpeed(PlaybackSpeed.x075)
    ..seek(const Duration(minutes: 2, seconds: 18));
  await tester.pump();
}

void main() {
  testWidgets('89 reader listen', (tester) async {
    await renderScreen(
      tester,
      'study/89_reader_listen',
      const ReaderScreen(materialId: 'week-1', tab: 'listen'),
      overrides: [
        ..._instant,
        readerRepositoryProvider.overrideWithValue(_Frame89Reader()),
      ],
      prepare: _at0218,
    );
  });

  testWidgets('89 reader listen, sample timing', (tester) async {
    // The sample transcript as it is: 02:18 falls in the fourth sentence.
    await renderScreen(
      tester,
      'study/89_reader_listen_sample',
      const ReaderScreen(materialId: 'week-1', tab: 'listen'),
      overrides: _instant,
      prepare: _at0218,
    );
  });
}
