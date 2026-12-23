/// Test doubles for the reader (87–89): the sample reader repository with
/// single calls replaced.
library;

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_reader_repository.dart';
import 'package:classmeet/data/models/reader.dart';
import 'package:classmeet/data/repositories/reader_repository.dart';

/// The sample [FakeReaderRepository] (instant answers), with any of
/// [onAddHighlight], [onMindMap] or [onTranscript] answering instead. Each
/// gets the sample repository as `base` to fall back on.
class TestReaderRepository implements ReaderRepository {
  TestReaderRepository({
    this.onAddHighlight,
    this.onMindMap,
    this.onTranscript,
    this.onSaveNote,
    FakeConfig config = FakeConfig.instant,
  }) : base = FakeReaderRepository(config);

  final FakeReaderRepository base;
  final Future<Highlight> Function(Highlight highlight, ReaderRepository base)?
  onAddHighlight;
  final Future<MindMap> Function(String materialId, ReaderRepository base)?
  onMindMap;
  final Future<Transcript> Function(String materialId, ReaderRepository base)?
  onTranscript;
  final Future<SavedNote> Function(SavedNote note, ReaderRepository base)?
  onSaveNote;

  @override
  Future<List<ReaderSection>> fetchSections(String materialId) =>
      base.fetchSections(materialId);

  @override
  Future<List<Highlight>> fetchHighlights(String materialId) =>
      base.fetchHighlights(materialId);

  @override
  Future<Highlight> addHighlight(Highlight highlight) =>
      onAddHighlight?.call(highlight, base) ?? base.addHighlight(highlight);

  @override
  Future<List<SavedNote>> fetchNotes(String materialId) =>
      base.fetchNotes(materialId);

  @override
  Future<SavedNote> saveNote(SavedNote note) =>
      onSaveNote?.call(note, base) ?? base.saveNote(note);

  @override
  Future<void> deleteNote(String noteId) => base.deleteNote(noteId);

  @override
  Future<MindMap> fetchMindMap(String materialId) =>
      onMindMap?.call(materialId, base) ?? base.fetchMindMap(materialId);

  @override
  Future<Transcript> fetchTranscript(String materialId) =>
      onTranscript?.call(materialId, base) ?? base.fetchTranscript(materialId);

  @override
  Future<ReaderSummary> fetchSummary(String materialId) =>
      base.fetchSummary(materialId);

  @override
  Future<WorkedExample?> fetchWorkedExample(String materialId) =>
      base.fetchWorkedExample(materialId);

  @override
  Future<VisualSummary> fetchVisualSummary(String materialId) =>
      base.fetchVisualSummary(materialId);
}
